package com.privateagent.private_agent

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject

class InboxNotificationListenerService : NotificationListenerService() {

    companion object {
        private val recentItems = ArrayDeque<JSONObject>()

        fun getRecentJson(): String {
            val arr = JSONArray()
            synchronized(recentItems) {
                recentItems.forEach { arr.put(it) }
            }
            return arr.toString()
        }
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val extras = sbn.notification?.extras ?: return
        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
        if (title.isBlank() && text.isBlank()) return

        val obj = JSONObject().apply {
            put("package", sbn.packageName ?: "")
            put("title", title)
            put("text", text)
            put("time", sbn.postTime)
        }

        synchronized(recentItems) {
            recentItems.addFirst(obj)
            while (recentItems.size > 30) {
                recentItems.removeLast()
            }
        }
    }
}
