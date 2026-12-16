package site.zerodev.tawfeeri

import android.content.ContentUris
import android.content.ContentValues
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * Native helpers for Tawfeeri:
 *  - saveFile:   copy a file into Download/Tawfeeri/<subdir> (MediaStore on Android 10+)
 *  - listFiles:  list the files the app saved in that folder
 *  - readFile:   read one of those files back
 */
class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveFile" -> runAsync(result) { saveFile(call) }
                    "listFiles" -> runAsync(result) { listFiles(call) }
                    "readFile" -> runAsync(result) { readFile(call) }
                    else -> result.notImplemented()
                }
            }
    }

    private fun runAsync(result: MethodChannel.Result, block: () -> Any?) {
        worker.execute {
            try {
                val value = block()
                runOnUiThread { result.success(value) }
            } catch (e: Exception) {
                runOnUiThread { result.error("NATIVE_ERROR", e.message, null) }
            }
        }
    }

    // ---------------------------------------------------------------- files
    private fun appFolder(sub: String): File {
        val base = getExternalFilesDir(null) ?: filesDir
        val dir = File(base, "Tawfeeri/$sub")
        if (!dir.exists()) dir.mkdirs()
        return dir
    }

    private fun saveFile(call: MethodCall): String? {
        val src = call.argument<String>("srcPath") ?: return null
        val name = call.argument<String>("name") ?: return null
        val sub = call.argument<String>("subdir") ?: "Files"
        val mime = call.argument<String>("mime") ?: "application/octet-stream"
        val srcFile = File(src)
        if (!srcFile.exists()) return null

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues()
            values.put(MediaStore.MediaColumns.DISPLAY_NAME, name)
            values.put(MediaStore.MediaColumns.MIME_TYPE, mime)
            values.put(MediaStore.MediaColumns.RELATIVE_PATH, "Download/Tawfeeri/$sub")
            values.put(MediaStore.MediaColumns.IS_PENDING, 1)
            val resolver = contentResolver
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values) ?: return null
            try {
                resolver.openOutputStream(uri)?.use { out ->
                    srcFile.inputStream().use { input -> input.copyTo(out) }
                }
                val done = ContentValues()
                done.put(MediaStore.MediaColumns.IS_PENDING, 0)
                resolver.update(uri, done, null, null)
            } catch (e: Exception) {
                resolver.delete(uri, null, null)
                throw e
            }
            return "Download/Tawfeeri/$sub/$name"
        }

        // Android 9 and below: app-specific external folder, no permission needed.
        val target = File(appFolder(sub), name)
        srcFile.copyTo(target, true)
        return target.absolutePath
    }

    private fun listFiles(call: MethodCall): List<Map<String, Any?>> {
        val sub = call.argument<String>("subdir") ?: return emptyList()
        val out = ArrayList<Map<String, Any?>>()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val collection = MediaStore.Downloads.EXTERNAL_CONTENT_URI
            val projection = arrayOf(
                MediaStore.MediaColumns._ID,
                MediaStore.MediaColumns.DISPLAY_NAME,
                MediaStore.MediaColumns.SIZE,
                MediaStore.MediaColumns.DATE_MODIFIED,
            )
            val selection = MediaStore.MediaColumns.RELATIVE_PATH + " LIKE ?"
            val args = arrayOf("Download/Tawfeeri/$sub/%")
            val order = MediaStore.MediaColumns.DATE_MODIFIED + " DESC"
            contentResolver.query(collection, projection, selection, args, order)?.use { cursor ->
                val idCol = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns._ID)
                val nameCol = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.DISPLAY_NAME)
                val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.SIZE)
                val dateCol = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.DATE_MODIFIED)
                while (cursor.moveToNext()) {
                    val uri = ContentUris.withAppendedId(collection, cursor.getLong(idCol))
                    val entry = HashMap<String, Any?>()
                    entry["name"] = cursor.getString(nameCol)
                    entry["uri"] = uri.toString()
                    entry["size"] = cursor.getLong(sizeCol)
                    entry["modified"] = cursor.getLong(dateCol) * 1000L
                    out.add(entry)
                }
            }
            return out
        }

        val files = appFolder(sub).listFiles() ?: return out
        files.sortByDescending { it.lastModified() }
        for (f in files) {
            if (!f.isFile) continue
            val entry = HashMap<String, Any?>()
            entry["name"] = f.name
            entry["uri"] = f.absolutePath
            entry["size"] = f.length()
            entry["modified"] = f.lastModified()
            out.add(entry)
        }
        return out
    }

    private fun readFile(call: MethodCall): ByteArray? {
        val location = call.argument<String>("uri") ?: return null
        if (location.startsWith("content://")) {
            return contentResolver.openInputStream(Uri.parse(location))?.use { it.readBytes() }
        }
        return File(location).readBytes()
    }

    companion object {
        private const val CHANNEL = "tawfeeri/native"
    }
}
