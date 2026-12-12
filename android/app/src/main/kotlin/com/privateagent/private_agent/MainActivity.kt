package com.privateagent.private_agent

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CaptureRequest
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.ImageReader
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.AlarmClock
import android.provider.ContactsContract
import android.provider.Settings
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import android.telephony.SmsManager
import android.view.Surface
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream
import kotlin.math.sqrt

class MainActivity : FlutterActivity(), SensorEventListener {

    private var speechSink: EventChannel.EventSink? = null
    private var sentrySink: EventChannel.EventSink? = null
    private var gestureSink: EventChannel.EventSink? = null

    private var speechRecognizer: SpeechRecognizer? = null
    private var mediaPlayer: MediaPlayer? = null

    private lateinit var sensorManager: SensorManager
    private var accelSensor: Sensor? = null
    private var proxSensor: Sensor? = null
    private var sentryArmed = false
    private var airGesturesArmed = false
    private var lastSentryTriggerMs = 0L
    private var lastWaveMs = 0L

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        accelSensor = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        proxSensor = sensorManager.getDefaultSensor(Sensor.TYPE_PROXIMITY)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.privateagent/speech_events")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(args: Any?, sink: EventChannel.EventSink?) { speechSink = sink }
                override fun onCancel(args: Any?) { speechSink = null }
            })

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.privateagent/sentry_events")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(args: Any?, sink: EventChannel.EventSink?) { sentrySink = sink }
                override fun onCancel(args: Any?) { sentrySink = null }
            })

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.privateagent/gesture_events")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(args: Any?, sink: EventChannel.EventSink?) { gestureSink = sink }
                override fun onCancel(args: Any?) { gestureSink = null }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.privateagent/accessibility")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isAccessibilityEnabled" -> result.success(isAccessibilityEnabled())
                    "openAccessibilitySettings" -> {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(true)
                    }
                    "openOverlaySettings" -> {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName")
                        )
                        startActivity(intent)
                        result.success(true)
                    }
                    "openBatteryOptimizationSettings" -> {
                        startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                        result.success(true)
                    }
                    "isNotificationListenerEnabled" -> result.success(isNotificationListenerEnabled())
                    "openNotificationListenerSettings" -> {
                        startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                        result.success(true)
                    }
                    "dumpScreen" -> result.success(AgentAccessibilityService.instance?.dumpScreenJson() ?: "[]")
                    "tap" -> {
                        val x = (call.argument<Number>("x") ?: 0).toFloat()
                        val y = (call.argument<Number>("y") ?: 0).toFloat()
                        result.success(AgentAccessibilityService.instance?.tap(x, y) ?: false)
                    }
                    "swipe" -> {
                        val x1 = (call.argument<Number>("x1") ?: 0).toFloat()
                        val y1 = (call.argument<Number>("y1") ?: 0).toFloat()
                        val x2 = (call.argument<Number>("x2") ?: 0).toFloat()
                        val y2 = (call.argument<Number>("y2") ?: 0).toFloat()
                        val dur = (call.argument<Number>("durationMs") ?: 350).toLong()
                        result.success(AgentAccessibilityService.instance?.swipe(x1, y1, x2, y2, dur) ?: false)
                    }
                    "inputText" -> {
                        val txt = call.argument<String>("text") ?: ""
                        result.success(AgentAccessibilityService.instance?.inputText(txt) ?: false)
                    }
                    "performGlobalAction" -> {
                        val action = call.argument<String>("action") ?: "back"
                        result.success(AgentAccessibilityService.instance?.performActionByName(action) ?: false)
                    }
                    "takeScreenshot" -> {
                        val svc = AgentAccessibilityService.instance
                        if (svc == null) {
                            result.success(null)
                        } else {
                            svc.captureScreenToCache { path -> result.success(path) }
                        }
                    }
                    "captureCameraPhoto" -> {
                        val front = call.argument<Boolean>("front") ?: true
                        captureSilentPhoto(front) { path -> result.success(path) }
                    }
                    "startMacroRecording" -> {
                        val svc = AgentAccessibilityService.instance
                        if (svc != null) {
                            svc.startMacroRecording()
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                    "stopMacroRecording" -> {
                        result.success(AgentAccessibilityService.instance?.stopMacroRecording() ?: "[]")
                    }
                    "getInstalledApps" -> result.success(getInstalledAppsJson())
                    "launchApp" -> {
                        val pkg = call.argument<String>("packageName") ?: ""
                        val launch = packageManager.getLaunchIntentForPackage(pkg)
                        if (launch != null) {
                            launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(launch)
                            result.success(true)
                        } else {
                            result.success(false)
                        }
                    }
                    "getContacts" -> result.success(getContactsJson())
                    "getSmsMessages" -> {
                        val limit = call.argument<Int>("limit") ?: 15
                        result.success(getSmsMessagesJson(limit))
                    }
                    "sendSms" -> {
                        val num = call.argument<String>("number") ?: ""
                        val msg = call.argument<String>("message") ?: ""
                        result.success(sendSmsDirect(num, msg))
                    }
                    "getEmailNotifications" -> result.success(InboxNotificationListenerService.getRecentJson())
                    "getBatteryStatus" -> result.success(getBatteryStatusMap())
                    "getDeviceInfo" -> result.success(getDeviceInfoMap())
                    "setBrightness" -> {
                        val lvl = (call.argument<Number>("level") ?: 0.5).toFloat().coerceIn(0.05f, 1.0f)
                        runOnUiThread {
                            val lp = window.attributes
                            lp.screenBrightness = lvl
                            window.attributes = lp
                        }
                        result.success(true)
                    }
                    "setVolume" -> {
                        val lvl = (call.argument<Number>("level") ?: 0.5).toDouble().coerceIn(0.0, 1.0)
                        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                        am.setStreamVolume(AudioManager.STREAM_MUSIC, (max * lvl).toInt(), 0)
                        result.success(true)
                    }
                    "setAlarm" -> {
                        val h = call.argument<Int>("hour") ?: 7
                        val m = call.argument<Int>("minute") ?: 0
                        val lbl = call.argument<String>("label") ?: "JARVIS Alarm"
                        val intent = Intent(AlarmClock.ACTION_SET_ALARM).apply {
                            putExtra(AlarmClock.EXTRA_HOUR, h)
                            putExtra(AlarmClock.EXTRA_MINUTES, m)
                            putExtra(AlarmClock.EXTRA_MESSAGE, lbl)
                            putExtra(AlarmClock.EXTRA_SKIP_UI, true)
                        }
                        try {
                            startActivity(intent)
                            result.success(true)
                        } catch (_: Exception) {
                            result.success(false)
                        }
                    }
                    "startSentryMode" -> {
                        sentryArmed = accelSensor != null
                        if (sentryArmed) {
                            sensorManager.registerListener(this, accelSensor, SensorManager.SENSOR_DELAY_UI)
                        }
                        result.success(sentryArmed)
                    }
                    "stopSentryMode" -> {
                        sentryArmed = false
                        updateSensorRegistration()
                        result.success(true)
                    }
                    "startAirGestures" -> {
                        airGesturesArmed = proxSensor != null
                        if (airGesturesArmed) {
                            sensorManager.registerListener(this, proxSensor, SensorManager.SENSOR_DELAY_UI)
                        }
                        result.success(airGesturesArmed)
                    }
                    "stopAirGestures" -> {
                        airGesturesArmed = false
                        updateSensorRegistration()
                        result.success(true)
                    }
                    "showLocalNotification" -> {
                        val title = call.argument<String>("title") ?: "JARVIS v2"
                        val body = call.argument<String>("body") ?: ""
                        showSimpleNotification(title, body)
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.privateagent/speech")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startVoiceRecognition" -> {
                        val locale = call.argument<String>("locale") ?: "te-IN"
                        result.success(startSpeechRecognition(locale))
                    }
                    "stopVoiceRecognition" -> {
                        runOnUiThread { speechRecognizer?.stopListening() }
                        result.success(true)
                    }
                    "playAudioFile" -> {
                        val path = call.argument<String>("path") ?: ""
                        result.success(playAudioFile(path))
                    }
                    "stopAudioFile" -> {
                        stopAudioFile()
                        result.success(true)
                    }
                    "startAlwaysOnService" -> {
                        val intent = Intent(this, JarvisVoiceService::class.java)
                        ContextCompat.startForegroundService(this, intent)
                        result.success(true)
                    }
                    "stopAlwaysOnService" -> {
                        stopService(Intent(this, JarvisVoiceService::class.java))
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun updateSensorRegistration() {
        sensorManager.unregisterListener(this)
        if (sentryArmed && accelSensor != null) {
            sensorManager.registerListener(this, accelSensor, SensorManager.SENSOR_DELAY_UI)
        }
        if (airGesturesArmed && proxSensor != null) {
            sensorManager.registerListener(this, proxSensor, SensorManager.SENSOR_DELAY_UI)
        }
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event == null) return
        val now = System.currentTimeMillis()
        if (sentryArmed && event.sensor.type == Sensor.TYPE_ACCELEROMETER) {
            val g = sqrt(
                event.values[0] * event.values[0] +
                    event.values[1] * event.values[1] +
                    event.values[2] * event.values[2]
            )
            if (kotlin.math.abs(g - SensorManager.GRAVITY_EARTH) > 3.2f && now - lastSentryTriggerMs > 6000L) {
                lastSentryTriggerMs = now
                try {
                    val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                    RingtoneManager.getRingtone(this, uri)?.play()
                } catch (_: Exception) {}
                runOnUiThread {
                    sentrySink?.success(mapOf("type" to "sentry_breach", "delta" to g))
                }
            }
        } else if (airGesturesArmed && event.sensor.type == Sensor.TYPE_PROXIMITY) {
            val maxRange = proxSensor?.maximumRange ?: 5f
            if (event.values[0] < maxRange && now - lastWaveMs > 1800L) {
                lastWaveMs = now
                runOnUiThread {
                    gestureSink?.success(mapOf("type" to "air_gesture_wave"))
                }
            }
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    private fun startSpeechRecognition(locale: String): Boolean {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            return false
        }
        runOnUiThread {
            try {
                speechRecognizer?.destroy()
                speechRecognizer = SpeechRecognizer.createSpeechRecognizer(this)
                speechRecognizer?.setRecognitionListener(object : RecognitionListener {
                    override fun onReadyForSpeech(params: Bundle?) {
                        speechSink?.success(mapOf("type" to "status", "status" to "listening"))
                    }
                    override fun onBeginningOfSpeech() {}
                    override fun onRmsChanged(rmsdB: Float) {
                        speechSink?.success(mapOf("type" to "rms", "rms" to rmsdB))
                    }
                    override fun onBufferReceived(buffer: ByteArray?) {}
                    override fun onEndOfSpeech() {
                        speechSink?.success(mapOf("type" to "status", "status" to "processing"))
                    }
                    override fun onError(error: Int) {
                        speechSink?.success(mapOf("type" to "error", "code" to error))
                    }
                    override fun onResults(results: Bundle?) {
                        val list = results?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val text = list?.firstOrNull() ?: ""
                        speechSink?.success(mapOf("type" to "final", "text" to text))
                    }
                    override fun onPartialResults(partialResults: Bundle?) {
                        val list = partialResults?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)
                        val text = list?.firstOrNull() ?: ""
                        if (text.isNotEmpty()) {
                            speechSink?.success(mapOf("type" to "partial", "text" to text))
                        }
                    }
                    override fun onEvent(eventType: Int, params: Bundle?) {}
                })

                val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, locale)
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, locale)
                    putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                    putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
                }
                speechRecognizer?.startListening(intent)
            } catch (_: Exception) {
                speechSink?.success(mapOf("type" to "error", "code" to -1))
            }
        }
        return true
    }

    private fun playAudioFile(path: String): Boolean {
        return try {
            stopAudioFile()
            val mp = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ASSISTANT)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build()
                )
                setDataSource(path)
                setOnCompletionListener {
                    speechSink?.success(mapOf("type" to "status", "status" to "audioDone"))
                }
                setOnErrorListener { _, _, _ ->
                    speechSink?.success(mapOf("type" to "status", "status" to "audioDone"))
                    true
                }
                prepare()
                start()
            }
            mediaPlayer = mp
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun stopAudioFile() {
        try {
            mediaPlayer?.stop()
            mediaPlayer?.release()
        } catch (_: Exception) {}
        mediaPlayer = null
    }

    private fun isAccessibilityEnabled(): Boolean {
        if (AgentAccessibilityService.instance != null) return true
        val expected = ComponentName(this, AgentAccessibilityService::class.java).flattenToString()
        val enabled = Settings.Secure.getString(contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES) ?: ""
        return enabled.contains(expected)
    }

    private fun isNotificationListenerEnabled(): Boolean {
        val enabled = Settings.Secure.getString(contentResolver, "enabled_notification_listeners") ?: ""
        return enabled.contains(packageName)
    }

    private fun getInstalledAppsJson(): String {
        val arr = JSONArray()
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val infos = packageManager.queryIntentActivities(intent, 0)
        for (ri in infos) {
            val obj = JSONObject()
            obj.put("name", ri.loadLabel(packageManager).toString())
            obj.put("packageName", ri.activityInfo.packageName)
            arr.put(obj)
        }
        return arr.toString()
    }

    private fun getContactsJson(): String {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_CONTACTS) !=
            PackageManager.PERMISSION_GRANTED
        ) return "[]"
        val arr = JSONArray()
        contentResolver.query(
            ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
            arrayOf(
                ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME,
                ContactsContract.CommonDataKinds.Phone.NUMBER
            ),
            null,
            null,
            ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME + " ASC"
        )?.use { c ->
            while (c.moveToNext() && arr.length() < 60) {
                val obj = JSONObject()
                obj.put("name", c.getString(0) ?: "")
                obj.put("number", c.getString(1) ?: "")
                arr.put(obj)
            }
        }
        return arr.toString()
    }

    private fun getSmsMessagesJson(limit: Int): String {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_SMS) !=
            PackageManager.PERMISSION_GRANTED
        ) return "[]"
        val arr = JSONArray()
        contentResolver.query(
            Uri.parse("content://sms/inbox"),
            arrayOf("address", "body", "date"),
            null,
            null,
            "date DESC"
        )?.use { c ->
            while (c.moveToNext() && arr.length() < limit) {
                val obj = JSONObject()
                obj.put("address", c.getString(0) ?: "")
                obj.put("body", c.getString(1) ?: "")
                obj.put("date", c.getLong(2))
                arr.put(obj)
            }
        }
        return arr.toString()
    }

    private fun sendSmsDirect(number: String, message: String): Boolean {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.SEND_SMS) !=
            PackageManager.PERMISSION_GRANTED
        ) return false
        return try {
            val smsManager = getSystemService(SmsManager::class.java)
            smsManager.sendTextMessage(number, null, message, null, null)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun getBatteryStatusMap(): Map<String, Any> {
        val statusIntent = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = statusIntent?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = statusIntent?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
        val pct = if (level >= 0 && scale > 0) (level * 100 / scale) else 0
        val tempTenths = statusIntent?.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 250) ?: 250
        val voltageMv = statusIntent?.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 3900) ?: 3900
        val status = statusIntent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
        val isCharging = status == BatteryManager.BATTERY_STATUS_CHARGING || status == BatteryManager.BATTERY_STATUS_FULL
        val bm = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
        val currentUa = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CURRENT_NOW)
        val watts = kotlin.math.abs((voltageMv / 1000.0) * (currentUa / 1_000_000.0))
        return mapOf(
            "level" to pct,
            "tempC" to String.format("%.1f", tempTenths / 10.0),
            "voltageMv" to voltageMv,
            "isCharging" to isCharging,
            "watts" to String.format("%.1f", watts)
        )
    }

    private fun getDeviceInfoMap(): Map<String, Any> {
        return mapOf(
            "model" to "${Build.MANUFACTURER} ${Build.MODEL}",
            "androidVersion" to Build.VERSION.RELEASE,
            "sdkInt" to Build.VERSION.SDK_INT
        )
    }

    private fun showSimpleNotification(title: String, body: String) {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channelId = "jarvis_v2_alerts"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel(channelId, "JARVIS v2 Alerts", NotificationManager.IMPORTANCE_HIGH)
            nm.createNotificationChannel(ch)
        }
        val notif = NotificationCompat.Builder(this, channelId)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .build()
        nm.notify((System.currentTimeMillis() % 10000).toInt(), notif)
    }

    private fun captureSilentPhoto(front: Boolean, callback: (String?) -> Unit) {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            callback(null)
            return
        }
        try {
            val cm = getSystemService(Context.CAMERA_SERVICE) as CameraManager
            val targetFacing = if (front) CameraCharacteristics.LENS_FACING_FRONT else CameraCharacteristics.LENS_FACING_BACK
            val camId = cm.cameraIdList.firstOrNull { id ->
                cm.getCameraCharacteristics(id).get(CameraCharacteristics.LENS_FACING) == targetFacing
            } ?: cm.cameraIdList.firstOrNull()
            if (camId == null) {
                callback(null)
                return
            }

            val reader = ImageReader.newInstance(640, 480, android.graphics.ImageFormat.JPEG, 1)
            val handler = Handler(Looper.getMainLooper())
            var cameraRef: CameraDevice? = null

            reader.setOnImageAvailableListener({ r ->
                try {
                    val img = r.acquireLatestImage()
                    val buf = img.planes[0].buffer
                    val bytes = ByteArray(buf.remaining())
                    buf.get(bytes)
                    img.close()
                    val out = File(cacheDir, "sentry_intruder_${System.currentTimeMillis()}.jpg")
                    FileOutputStream(out).use { it.write(bytes) }
                    cameraRef?.close()
                    r.close()
                    callback(out.absolutePath)
                } catch (_: Exception) {
                    cameraRef?.close()
                    r.close()
                    callback(null)
                }
            }, handler)

            cm.openCamera(camId, object : CameraDevice.StateCallback() {
                override fun onOpened(camera: CameraDevice) {
                    cameraRef = camera
                    val targets = listOf<Surface>(reader.surface)
                    camera.createCaptureSession(targets, object : CameraCaptureSession.StateCallback() {
                        override fun onConfigured(session: CameraCaptureSession) {
                            val req = camera.createCaptureRequest(CameraDevice.TEMPLATE_STILL_CAPTURE).apply {
                                addTarget(reader.surface)
                            }.build()
                            session.capture(req, null, handler)
                        }
                        override fun onConfigureFailed(session: CameraCaptureSession) {
                            camera.close()
                            callback(null)
                        }
                    }, handler)
                }
                override fun onDisconnected(camera: CameraDevice) {
                    camera.close()
                    callback(null)
                }
                override fun onError(camera: CameraDevice, error: Int) {
                    camera.close()
                    callback(null)
                }
            }, handler)
        } catch (_: Exception) {
            callback(null)
        }
    }

    override fun onDestroy() {
        sensorManager.unregisterListener(this)
        speechRecognizer?.destroy()
        stopAudioFile()
        super.onDestroy()
    }
}
