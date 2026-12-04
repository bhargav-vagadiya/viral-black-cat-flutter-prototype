package com.viralblackcat.viral_black_cat

import android.content.Context
import android.util.Base64
import android.view.Choreographer
import android.view.SurfaceView
import android.opengl.Matrix
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import com.google.android.filament.utils.ModelViewer
import io.flutter.plugin.platform.PlatformView
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * Native Filament-backed 3D Training Yard surface.
 *
 * Filament owns the render loop and GPU resources; Flutter only hosts this platform view.
 */
internal class FilamentTrainingYardPlatformView(
    context: Context,
    private val channel: MethodChannel,
    private val onDisposed: (FilamentTrainingYardPlatformView) -> Unit
) : PlatformView {
    private val surfaceView = SurfaceView(context)
    private val modelViewer = ModelViewer(surfaceView)
    private var disposed = false
    private var lifecyclePaused = false
    private var modelFitted = false
    private val soundHandler = Handler(Looper.getMainLooper())
    private var toneGenerator: ToneGenerator? = null
    private val targetNames = listOf(
        "Target_Normal", "Target_Normal_1", "Target_Normal_2", "Target_Normal_3", "Target_Normal_4", "Target_Normal_5",
        "Target_Moving", "Target_Moving_1", "Target_Moving_2",
        "Target_Decoy", "Target_Decoy_1", "Target_Decoy_2", "Target_Decoy_3",
        "Target_Boss"
    )

    private val frameCallback = object : Choreographer.FrameCallback {
        override fun doFrame(frameTimeNanos: Long) {
            if (disposed || lifecyclePaused) return
            if (!modelFitted && modelViewer.asset != null) {
                modelViewer.transformToUnitCube()
                modelFitted = true
            }
            modelViewer.render(frameTimeNanos)
            Choreographer.getInstance().postFrameCallback(this)
        }
    }

    init {
        val bytes = context.assets.open("bonk_rush_arena.gltf").use { it.readBytes() }
        val modelBuffer = ByteBuffer.allocateDirect(bytes.size)
            .order(ByteOrder.nativeOrder())
            .apply {
                put(bytes)
                rewind()
            }
        modelViewer.loadModelGltf(modelBuffer) { uri ->
            // Self-contained glTF: decode its embedded base64 vertex/index buffer.
            if (uri.startsWith("data:") && uri.contains(",")) {
                ByteBuffer.wrap(Base64.decode(uri.substringAfter(","), Base64.DEFAULT))
            } else {
                null
            }
        }
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "syncTargets" -> {
                    @Suppress("UNCHECKED_CAST")
                    val targets = call.argument<List<Map<String, Any>>>("targets") ?: emptyList()
                    syncTargets(targets)
                    result.success(null)
                }
                "playImpactSound" -> {
                    playTone(ToneGenerator.TONE_PROP_ACK, 90)
                    result.success(null)
                }
                "playFeedbackSound" -> {
                    val kind = call.argument<String>("kind") ?: "miss"
                    val tone = if (kind == "decoy") ToneGenerator.TONE_PROP_NACK
                        else ToneGenerator.TONE_PROP_BEEP2
                    playTone(tone, 120)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        surfaceView.setOnTouchListener { _, event ->
            modelViewer.onTouchEvent(event)
            true
        }

        // Conservative mobile defaults; profiling will determine final quality tiers.
        modelViewer.view.renderQuality = modelViewer.view.renderQuality.apply {
            hdrColorBuffer = com.google.android.filament.View.QualityLevel.MEDIUM
        }
        modelViewer.view.antiAliasing = com.google.android.filament.View.AntiAliasing.FXAA
        Choreographer.getInstance().postFrameCallback(frameCallback)
    }

    private fun playTone(tone: Int, durationMs: Int) {
        if (disposed) return
        try {
            if (toneGenerator == null) {
                toneGenerator = ToneGenerator(AudioManager.STREAM_MUSIC, 72)
            }
            toneGenerator?.startTone(tone, durationMs)
            soundHandler.postDelayed({
                if (!disposed) toneGenerator?.stopTone()
            }, durationMs + 20L)
        } catch (_: RuntimeException) {
            // Audio is non-critical; gameplay must continue if the device denies it.
        }
    }

    private fun syncTargets(targets: List<Map<String, Any>>) {
        val asset = modelViewer.asset ?: return
        val engine = modelViewer.engine
        val transforms = engine.transformManager
        val grouped = mapOf(
            "normal" to targetNames.take(6),
            "moving" to targetNames.slice(6..8),
            "decoy" to targetNames.slice(9..12),
            "boss" to targetNames.takeLast(1)
        )
        val groupedTargets = targets.groupBy { it["type"] as? String ?: "normal" }
        // Keep environment props out of the active combat lane until level layouts use them.
        listOf("Arena_Crate", "Arena_Barrel").forEach { name ->
            val entity = asset.getFirstEntityByName(name)
            if (entity != 0 && transforms.hasComponent(entity)) {
                val matrix = FloatArray(16)
                Matrix.setIdentityM(matrix, 0)
                Matrix.scaleM(matrix, 0, 0.0001f, 0.0001f, 0.0001f)
                transforms.setTransform(transforms.getInstance(entity), matrix)
            }
        }
        for ((type, names) in grouped) {
            val entries = groupedTargets[type].orEmpty()
            names.forEachIndexed { index, name ->
                val entity = asset.getFirstEntityByName(name)
                if (entity == 0 || !transforms.hasComponent(entity)) return@forEachIndexed
                val instance = transforms.getInstance(entity)
                val target = entries.getOrNull(index)
                val matrix = FloatArray(16)
                Matrix.setIdentityM(matrix, 0)
                if (target == null) {
                    Matrix.scaleM(matrix, 0, 0.0001f, 0.0001f, 0.0001f)
                    Matrix.translateM(matrix, 0, 0f, 0f, -100f)
                } else {
                    val x = (target["x"] as? Number)?.toFloat() ?: 0f
                    val y = (target["y"] as? Number)?.toFloat() ?: 0f
                    val z = (target["z"] as? Number)?.toFloat() ?: 0.25f
                    val scale = (target["scale"] as? Number)?.toFloat() ?: 1f
                    Matrix.translateM(matrix, 0, x, y, z)
                    Matrix.scaleM(matrix, 0, scale, scale, scale)
                }
                transforms.setTransform(instance, matrix)
            }
        }
    }

    override fun getView() = surfaceView

    fun pauseForLifecycle() {
        lifecyclePaused = true
        Choreographer.getInstance().removeFrameCallback(frameCallback)
    }

    fun resumeForLifecycle() {
        if (disposed || !lifecyclePaused) return
        lifecyclePaused = false
        Choreographer.getInstance().postFrameCallback(frameCallback)
    }

    override fun dispose() {
        if (disposed) return
        disposed = true
        Choreographer.getInstance().removeFrameCallback(frameCallback)
        channel.setMethodCallHandler(null)
        soundHandler.removeCallbacksAndMessages(null)
        toneGenerator?.release()
        toneGenerator = null
        // ModelViewer owns its Filament engine and releases it from its SurfaceView
        // detach listener. Do not destroy it here as well (that would double-release it).
        onDisposed(this)
    }

    companion object {
        init {
            // Each Filament module has its own JNI library initializer. Loading only
            // Filament.init() leaves Manipulator's filament-utils JNI methods unbound.
            com.google.android.filament.Filament.init()
            com.google.android.filament.gltfio.Gltfio.init()
            com.google.android.filament.utils.Utils.init()
        }
    }
}
