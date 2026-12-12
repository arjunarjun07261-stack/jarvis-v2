package com.privateagent.private_agent

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.GestureDescription
import android.graphics.Bitmap
import android.graphics.Path
import android.graphics.Rect
import android.os.Build
import android.os.Bundle
import android.view.Display
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream

class AgentAccessibilityService : AccessibilityService() {

    companion object {
        @Volatile
        var instance: AgentAccessibilityService? = null
    }

    @Volatile
    var isMacroRecording: Boolean = false
    private val macroEvents = mutableListOf<JSONObject>()
    private var lastEventTimeMs: Long = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
    }

    override fun onUnbind(intent: android.content.Intent?): Boolean {
        instance = null
        return super.onUnbind(intent)
    }

    override fun onDestroy() {
        instance = null
        super.onDestroy()
    }

    override fun onInterrupt() {}

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (!isMacroRecording || event == null) return
        val now = System.currentTimeMillis()
        val delay = if (lastEventTimeMs == 0L) 400L else (now - lastEventTimeMs).coerceIn(250L, 2500L)

        when (event.eventType) {
            AccessibilityEvent.TYPE_VIEW_CLICKED -> {
                val src = event.source ?: return
                val rect = Rect()
                src.getBoundsInScreen(rect)
                if (!rect.isEmpty) {
                    val obj = JSONObject()
                    obj.put("action", "tap")
                    obj.put("x", rect.centerX())
                    obj.put("y", rect.centerY())
                    obj.put("delayMs", delay)
                    synchronized(macroEvents) { macroEvents.add(obj) }
                    lastEventTimeMs = now
                }
            }
            AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED -> {
                val txt = event.text?.joinToString(" ")?.trim() ?: ""
                if (txt.isNotEmpty()) {
                    val obj = JSONObject()
                    obj.put("action", "input")
                    obj.put("text", txt)
                    obj.put("delayMs", delay)
                    synchronized(macroEvents) { macroEvents.add(obj) }
                    lastEventTimeMs = now
                }
            }
        }
    }

    fun startMacroRecording() {
        synchronized(macroEvents) { macroEvents.clear() }
        lastEventTimeMs = 0L
        isMacroRecording = true
    }

    fun stopMacroRecording(): String {
        isMacroRecording = false
        val arr = JSONArray()
        synchronized(macroEvents) {
            macroEvents.forEach { arr.put(it) }
            macroEvents.clear()
        }
        return arr.toString()
    }

    fun dumpScreenJson(): String {
        val root = rootInActiveWindow ?: return "[]"
        val arr = JSONArray()
        collectNodes(root, arr, 0)
        return arr.toString()
    }

    private fun collectNodes(node: AccessibilityNodeInfo?, arr: JSONArray, depth: Int) {
        if (node == null || depth > 18 || arr.length() >= 120) return
        val rect = Rect()
        node.getBoundsInScreen(rect)
        val text = node.text?.toString()?.trim() ?: ""
        val desc = node.contentDescription?.toString()?.trim() ?: ""
        val viewId = node.viewIdResourceName ?: ""
        if (text.isNotEmpty() || desc.isNotEmpty() || node.isClickable || node.isEditable) {
            val obj = JSONObject()
            obj.put("text", text)
            obj.put("contentDesc", desc)
            obj.put("className", node.className?.toString() ?: "")
            obj.put("viewId", viewId)
            obj.put("clickable", node.isClickable)
            obj.put("editable", node.isEditable)
            obj.put("scrollable", node.isScrollable)
            obj.put("left", rect.left)
            obj.put("top", rect.top)
            obj.put("right", rect.right)
            obj.put("bottom", rect.bottom)
            arr.put(obj)
        }
        for (i in 0 until node.childCount) {
            collectNodes(node.getChild(i), arr, depth + 1)
        }
    }

    fun tap(x: Float, y: Float): Boolean {
        val path = Path().apply { moveTo(x, y) }
        val stroke = GestureDescription.StrokeDescription(path, 0, 80)
        val gesture = GestureDescription.Builder().addStroke(stroke).build()
        return dispatchGesture(gesture, null, null)
    }

    fun swipe(x1: Float, y1: Float, x2: Float, y2: Float, durationMs: Long): Boolean {
        val path = Path().apply {
            moveTo(x1, y1)
            lineTo(x2, y2)
        }
        val stroke = GestureDescription.StrokeDescription(path, 0, durationMs.coerceIn(100L, 2000L))
        val gesture = GestureDescription.Builder().addStroke(stroke).build()
        return dispatchGesture(gesture, null, null)
    }

    fun inputText(text: String): Boolean {
        val root = rootInActiveWindow ?: return false
        val focused = root.findFocus(AccessibilityNodeInfo.FOCUS_INPUT)
        val target = focused ?: findFirstEditable(root) ?: return false
        val args = Bundle().apply {
            putCharSequence(AccessibilityNodeInfo.ACTION_ARGUMENT_SET_TEXT_CHARSEQUENCE, text)
        }
        return target.performAction(AccessibilityNodeInfo.ACTION_SET_TEXT, args)
    }

    private fun findFirstEditable(node: AccessibilityNodeInfo?): AccessibilityNodeInfo? {
        if (node == null) return null
        if (node.isEditable) return node
        for (i in 0 until node.childCount) {
            val res = findFirstEditable(node.getChild(i))
            if (res != null) return res
        }
        return null
    }

    fun performActionByName(actionName: String): Boolean {
        return when (actionName.lowercase()) {
            "back" -> performGlobalAction(GLOBAL_ACTION_BACK)
            "home" -> performGlobalAction(GLOBAL_ACTION_HOME)
            "recents" -> performGlobalAction(GLOBAL_ACTION_RECENTS)
            "notifications" -> performGlobalAction(GLOBAL_ACTION_NOTIFICATIONS)
            else -> false
        }
    }

    fun captureScreenToCache(callback: (String?) -> Unit) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            callback(null)
            return
        }
        takeScreenshot(
            Display.DEFAULT_DISPLAY,
            mainExecutor,
            object : TakeScreenshotCallback {
                override fun onSuccess(screenshot: ScreenshotResult) {
                    try {
                        val hwBuffer = screenshot.hardwareBuffer
                        val bmp = Bitmap.wrapHardwareBuffer(hwBuffer, screenshot.colorSpace)
                        val soft = bmp?.copy(Bitmap.Config.ARGB_8888, false)
                        hwBuffer.close()
                        if (soft == null) {
                            callback(null)
                            return
                        }
                        val outFile = File(cacheDir, "jarvis_eye_${System.currentTimeMillis()}.png")
                        FileOutputStream(outFile).use { fos ->
                            soft.compress(Bitmap.CompressFormat.PNG, 92, fos)
                        }
                        callback(outFile.absolutePath)
                    } catch (_: Exception) {
                        callback(null)
                    }
                }

                override fun onFailure(errorCode: Int) {
                    callback(null)
                }
            }
        )
    }
}
