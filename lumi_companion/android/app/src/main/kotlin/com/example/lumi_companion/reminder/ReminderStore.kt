package com.example.lumi_companion.reminder

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper

internal data class Reminder(
    val id: Int,
    val content: String,
    val triggerAt: Long,
    val state: String,
    val days: String,
    val hour: Int?,
    val minute: Int?,
    val parentId: Int?,
)

internal class ReminderStore(context: Context) :
    SQLiteOpenHelper(context, "lumi_reminders.db", null, 2) {

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            "CREATE TABLE reminders (id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "content TEXT NOT NULL, trigger_at INTEGER NOT NULL, state TEXT NOT NULL, " +
                "days TEXT NOT NULL DEFAULT '', hour INTEGER, minute INTEGER, parent_id INTEGER)",
        )
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        if (oldVersion == 1 && newVersion == 2) {
            db.execSQL("ALTER TABLE reminders ADD COLUMN days TEXT NOT NULL DEFAULT ''")
            db.execSQL("ALTER TABLE reminders ADD COLUMN hour INTEGER")
            db.execSQL("ALTER TABLE reminders ADD COLUMN minute INTEGER")
            db.execSQL("ALTER TABLE reminders ADD COLUMN parent_id INTEGER")
        } else {
            throw IllegalStateException("Chưa hỗ trợ nâng cấp cơ sở dữ liệu nhắc việc.")
        }
    }

    fun <T> transaction(block: () -> T): T {
        val db = writableDatabase
        db.beginTransaction()
        try {
            val result = block()
            db.setTransactionSuccessful()
            return result
        } finally {
            db.endTransaction()
        }
    }

    fun insert(content: String, triggerAt: Long, days: List<Int> = emptyList(), parentId: Int? = null): Int {
        val values = ContentValues().apply {
            put("content", content)
            put("trigger_at", triggerAt)
            put("state", "scheduled")
            put("days", days.joinToString(","))
            if (days.isNotEmpty()) {
                val local = java.time.Instant.ofEpochMilli(triggerAt).atZone(java.time.ZoneId.systemDefault())
                put("hour", local.hour)
                put("minute", local.minute)
            }
            if (parentId != null) put("parent_id", parentId)
        }
        val id = writableDatabase.insertOrThrow("reminders", null, values)
        check(id in 1..Int.MAX_VALUE.toLong()) { "Không thể tạo mã lời nhắc." }
        return id.toInt()
    }

    fun find(id: Int): Reminder? =
        readableDatabase.query(
            "reminders",
            arrayOf("id", "content", "trigger_at", "state", "days", "hour", "minute", "parent_id"),
            "id = ?",
            arrayOf(id.toString()),
            null, null, null,
        ).use { cursor ->
            if (!cursor.moveToFirst()) null else Reminder(
                cursor.getInt(0), cursor.getString(1), cursor.getLong(2), cursor.getString(3),
                cursor.getString(4), if (cursor.isNull(5)) null else cursor.getInt(5),
                if (cursor.isNull(6)) null else cursor.getInt(6),
                if (cursor.isNull(7)) null else cursor.getInt(7),
            )
        }

    fun pending(): List<Reminder> = list("state IN (?, ?)", arrayOf("scheduled", "due"))

    fun all(): List<Reminder> = list(null, null)

    private fun list(selection: String?, args: Array<String>?): List<Reminder> =
        readableDatabase.query(
            "reminders",
            arrayOf("id", "content", "trigger_at", "state", "days", "hour", "minute", "parent_id"),
            selection,
            args,
            null, null, "trigger_at ASC, id ASC",
        ).use { cursor ->
            buildList {
                while (cursor.moveToNext()) {
                    add(Reminder(cursor.getInt(0), cursor.getString(1), cursor.getLong(2), cursor.getString(3),
                        cursor.getString(4), if (cursor.isNull(5)) null else cursor.getInt(5),
                        if (cursor.isNull(6)) null else cursor.getInt(6),
                        if (cursor.isNull(7)) null else cursor.getInt(7)))
                }
            }
        }

    fun update(id: Int, state: String, triggerAt: Long? = null) {
        val values = ContentValues().apply {
            put("state", state)
            if (triggerAt != null) put("trigger_at", triggerAt)
        }
        check(writableDatabase.update("reminders", values, "id = ?", arrayOf(id.toString())) == 1) {
            "Không tìm thấy lời nhắc."
        }
    }

    fun updateContent(id: Int, content: String) {
        val values = ContentValues().apply { put("content", content) }
        check(writableDatabase.update("reminders", values, "id = ?", arrayOf(id.toString())) == 1) {
            "Không tìm thấy lời nhắc."
        }
    }

    fun delete(id: Int) {
        writableDatabase.delete("reminders", "id = ?", arrayOf(id.toString()))
    }

    fun reparentChildren(oldId: Int, newId: Int) {
        val values = ContentValues().apply {
            put("parent_id", newId)
        }
        writableDatabase.update("reminders", values, "parent_id = ?", arrayOf(oldId.toString()))
    }
}
