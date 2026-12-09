package com.ion.connecteasedesktop

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import android.util.Log
import android.webkit.MimeTypeMap
import java.io.File
import java.io.FileInputStream

/**
 * Receive folder chosen by the user (Storage Access Framework).
 *
 * The server keeps writing incoming files into the app-scoped folder
 * (getExternalFilesDir), because the app has no broad storage permission
 * (Play policy). When a transfer finishes, the files are copied into the
 * folder the user picked (Download, Documents...) and the app-scoped copy is
 * deleted. If the copy fails, the original file stays where it is.
 */
object ReceiveFolder {
    private const val logTag = "ReceiveFolder"

    data class Result(val moved: Int, val failed: Int, val folderName: String?, val lostAccess: Boolean)

    fun get(context: Context): Pair<Uri, String>? {
        val prefs = context.getSharedPreferences(KEY_SHARED_PREFERENCES, Context.MODE_PRIVATE)
        val uri = prefs.getString(KEY_RECEIVE_TREE_URI, null)?.let {
            runCatching { Uri.parse(it) }.getOrNull()
        } ?: return null
        val name = prefs.getString(KEY_RECEIVE_TREE_NAME, null) ?: uri.lastPathSegment.orEmpty()
        return uri to name
    }

    fun save(context: Context, treeUri: Uri, name: String) {
        val flags = Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
        context.contentResolver.takePersistableUriPermission(treeUri, flags)
        val previous = get(context)?.first
        context.getSharedPreferences(KEY_SHARED_PREFERENCES, Context.MODE_PRIVATE).edit()
            .putString(KEY_RECEIVE_TREE_URI, treeUri.toString())
            .putString(KEY_RECEIVE_TREE_NAME, name)
            .apply()
        if (previous != null && previous != treeUri) releasePermission(context, previous)
    }

    fun clear(context: Context) {
        val previous = get(context)?.first
        context.getSharedPreferences(KEY_SHARED_PREFERENCES, Context.MODE_PRIVATE).edit()
            .remove(KEY_RECEIVE_TREE_URI)
            .remove(KEY_RECEIVE_TREE_NAME)
            .apply()
        if (previous != null) releasePermission(context, previous)
    }

    private fun releasePermission(context: Context, uri: Uri) {
        runCatching {
            context.contentResolver.releasePersistableUriPermission(
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
            )
        }
    }

    /**
     * Move the files of a finished transfer to the receive folder.
     * [basePath] is the destination directory used by the server and [names]
     * are the transfer entries relative to it (may contain sub-directories).
     * Returns null when no receive folder is configured.
     */
    fun moveReceived(context: Context, basePath: String, names: List<String>): Result? {
        val (treeUri, folderName) = get(context) ?: return null
        val appRoot = context.getExternalFilesDir(null)?.let {
            runCatching { it.canonicalFile }.getOrNull()
        } ?: return Result(0, names.size, folderName, false)

        val base = runCatching { File(basePath).canonicalFile }.getOrNull()
            ?: return Result(0, names.size, folderName, false)
        if (!isInside(appRoot, base) && base != appRoot) return Result(0, names.size, folderName, false)

        var moved = 0
        var failed = 0
        val touchedDirs = HashSet<File>()
        try {
            val rootDocId = DocumentsContract.getTreeDocumentId(treeUri)
            for (name in names) {
                val source = runCatching { File(base, name).canonicalFile }.getOrNull()
                if (source == null || !isInside(appRoot, source) || !source.isFile) {
                    // skipped by the sender (identical file) or invalid: nothing to move
                    continue
                }
                // keep the folder structure relative to the app-scoped root
                val relParts = source.parentFile!!.path
                    .removePrefix(appRoot.path)
                    .split(File.separatorChar)
                    .filter { it.isNotEmpty() }
                val parentDocId = ensureDirs(context, treeUri, rootDocId, relParts)
                if (parentDocId != null && copyFile(context, treeUri, parentDocId, source)) {
                    if (!source.delete()) Log.w(logTag, "Copied but could not delete $source")
                    source.parentFile?.let { touchedDirs.add(it) }
                    moved++
                } else {
                    failed++
                }
            }
            cleanupEmptyDirs(appRoot, touchedDirs)
        } catch (e: SecurityException) {
            Log.e(logTag, "Lost access to the receive folder", e)
            clear(context)
            return Result(moved, names.size - moved, folderName, true)
        } catch (e: Exception) {
            Log.e(logTag, "Failed to move received files", e)
            return Result(moved, names.size - moved, folderName, false)
        }
        return Result(moved, failed, folderName, false)
    }

    private fun isInside(root: File, file: File): Boolean =
        file.path.startsWith(root.path + File.separator)

    private fun ensureDirs(context: Context, treeUri: Uri, rootDocId: String, parts: List<String>): String? {
        var parentDocId = rootDocId
        for (part in parts) {
            parentDocId = findChild(context, treeUri, parentDocId, part, true)
                ?: DocumentsContract.createDocument(
                    context.contentResolver,
                    DocumentsContract.buildDocumentUriUsingTree(treeUri, parentDocId),
                    DocumentsContract.Document.MIME_TYPE_DIR,
                    part
                )?.let { DocumentsContract.getDocumentId(it) }
                ?: return null
        }
        return parentDocId
    }

    private fun findChild(context: Context, treeUri: Uri, parentDocId: String, name: String, dir: Boolean): String? {
        val childrenUri = DocumentsContract.buildChildDocumentsUriUsingTree(treeUri, parentDocId)
        context.contentResolver.query(
            childrenUri,
            arrayOf(
                DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                DocumentsContract.Document.COLUMN_MIME_TYPE
            ),
            null, null, null
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                val isDir = cursor.getString(2) == DocumentsContract.Document.MIME_TYPE_DIR
                if (cursor.getString(1) == name && isDir == dir) return cursor.getString(0)
            }
        }
        return null
    }

    private fun copyFile(context: Context, treeUri: Uri, parentDocId: String, source: File): Boolean {
        return try {
            val mime = MimeTypeMap.getSingleton()
                .getMimeTypeFromExtension(source.extension.lowercase())
                ?: "application/octet-stream"
            // the provider renames on conflict, e.g. "file (1).pdf"
            val docUri = DocumentsContract.createDocument(
                context.contentResolver,
                DocumentsContract.buildDocumentUriUsingTree(treeUri, parentDocId),
                mime,
                source.name
            ) ?: return false
            val ok = context.contentResolver.openOutputStream(docUri, "wt")?.use { output ->
                FileInputStream(source).use { input -> input.copyTo(output) }
            } != null
            if (!ok) runCatching { DocumentsContract.deleteDocument(context.contentResolver, docUri) }
            ok
        } catch (e: SecurityException) {
            throw e
        } catch (e: Exception) {
            Log.e(logTag, "Failed to copy $source", e)
            false
        }
    }

    /** Remove the directories emptied by the move, walking up but never past the app root. */
    private fun cleanupEmptyDirs(appRoot: File, dirs: Set<File>) {
        for (start in dirs.sortedByDescending { it.path.length }) {
            var dir: File? = start
            while (dir != null && isInside(appRoot, dir) && dir.listFiles()?.isEmpty() == true) {
                dir.delete()
                dir = dir.parentFile
            }
        }
    }
}
