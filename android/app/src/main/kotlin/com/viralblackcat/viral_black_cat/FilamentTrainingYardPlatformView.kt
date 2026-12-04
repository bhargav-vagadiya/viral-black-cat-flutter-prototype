package com.viralblackcat.viral_black_cat

import android.content.Context
import android.util.Base64
import android.view.Choreographer
import android.view.SurfaceView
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
    private val onDisposed: (FilamentTrainingYardPlatformView) -> Unit
) : PlatformView {
    private val surfaceView = SurfaceView(context)
    private val modelViewer = ModelViewer(surfaceView)
    private var disposed = false
    private var lifecyclePaused = false
    private var modelFitted = false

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
