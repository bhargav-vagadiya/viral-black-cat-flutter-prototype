package com.viralblackcat.viral_black_cat

import android.content.Context
import android.graphics.PixelFormat
import android.graphics.SurfaceTexture
import android.media.MediaPlayer
import android.opengl.GLES11Ext
import android.opengl.GLES20
import android.opengl.GLSurfaceView
import android.opengl.Matrix
import android.view.Surface
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.nio.FloatBuffer
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10

/**
 * Decodes an MP4 into an external OES texture and renders a keyed, transparent
 * frame into this Android platform view. The source video is never re-encoded.
 */
internal class ChromaVideoSurface(
    context: Context,
    private val assetName: String,
    private val shouldLoop: Boolean
) : GLSurfaceView(context), GLSurfaceView.Renderer,
    SurfaceTexture.OnFrameAvailableListener {

    private var oesTexture = 0
    private var surfaceTexture: SurfaceTexture? = null
    private var videoSurface: Surface? = null
    private var mediaPlayer: MediaPlayer? = null
    private var program = 0
    private var positionLocation = -1
    private var texCoordLocation = -1
    private var samplerLocation = -1
    private var matrixLocation = -1
    private var frameAvailable = false
    private var prepared = false
    private var gameplayPaused = false
    private var lifecyclePaused = false
    private var released = false
    private val transform = FloatArray(16).also { Matrix.setIdentityM(it, 0) }
    private val vertices: FloatBuffer = floatBuffer(
        floatArrayOf(
            -1f, -1f, 0f, 1f,
             1f, -1f, 1f, 1f,
            -1f,  1f, 0f, 0f,
             1f,  1f, 1f, 0f
        )
    )

    init {
        setEGLContextClientVersion(2)
        setEGLConfigChooser(8, 8, 8, 8, 16, 0)
        holder.setFormat(PixelFormat.TRANSLUCENT)
        setZOrderMediaOverlay(true)
        setBackgroundColor(android.graphics.Color.TRANSPARENT)
        setRenderer(this)
        renderMode = RENDERMODE_CONTINUOUSLY
        preserveEGLContextOnPause = false
    }

    override fun onSurfaceCreated(gl: GL10?, config: EGLConfig?) {
        GLES20.glClearColor(0f, 0f, 0f, 0f)
        oesTexture = createExternalTexture()
        val newTexture = SurfaceTexture(oesTexture)
        newTexture.setOnFrameAvailableListener(this)
        surfaceTexture = newTexture
        program = createProgram(VERTEX_SHADER, FRAGMENT_SHADER)
        positionLocation = GLES20.glGetAttribLocation(program, "aPosition")
        texCoordLocation = GLES20.glGetAttribLocation(program, "aTexCoord")
        samplerLocation = GLES20.glGetUniformLocation(program, "uTexture")
        matrixLocation = GLES20.glGetUniformLocation(program, "uTexMatrix")

        val newSurface = Surface(newTexture)
        val oldSurface = videoSurface
        videoSurface = newSurface
        val player = mediaPlayer
        if (player == null) {
            startPlayer(newSurface)
        } else {
            try {
                player.setSurface(newSurface)
            } catch (_: IllegalStateException) {
                // The player may already be releasing during view teardown.
            }
            oldSurface?.release()
        }
    }

    override fun onSurfaceChanged(gl: GL10?, width: Int, height: Int) {
        GLES20.glViewport(0, 0, width, height)
    }

    override fun onDrawFrame(gl: GL10?) {
        GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT)
        val texture = surfaceTexture ?: return
        synchronized(this) {
            if (frameAvailable) {
                try {
                    texture.updateTexImage()
                    texture.getTransformMatrix(transform)
                } catch (_: RuntimeException) {
                    // Ignore a frame arriving while Android is recreating the GL surface.
                }
                frameAvailable = false
            }
        }
        if (program == 0) return

        GLES20.glUseProgram(program)
        vertices.position(0)
        GLES20.glEnableVertexAttribArray(positionLocation)
        GLES20.glVertexAttribPointer(
            positionLocation, 2, GLES20.GL_FLOAT, false, 16, vertices
        )
        vertices.position(2)
        GLES20.glEnableVertexAttribArray(texCoordLocation)
        GLES20.glVertexAttribPointer(
            texCoordLocation, 2, GLES20.GL_FLOAT, false, 16, vertices
        )
        GLES20.glActiveTexture(GLES20.GL_TEXTURE0)
        GLES20.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, oesTexture)
        GLES20.glUniform1i(samplerLocation, 0)
        GLES20.glUniformMatrix4fv(matrixLocation, 1, false, transform, 0)
        GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP, 0, 4)
        GLES20.glDisableVertexAttribArray(positionLocation)
        GLES20.glDisableVertexAttribArray(texCoordLocation)
    }

    @Synchronized
    override fun onFrameAvailable(surface: SurfaceTexture?) {
        frameAvailable = true
    }

    private fun startPlayer(output: Surface) {
        if (released || mediaPlayer != null) return
        try {
            val descriptor = context.assets.openFd(assetName)
            val player = MediaPlayer()
            try {
                player.setDataSource(
                    descriptor.fileDescriptor,
                    descriptor.startOffset,
                    descriptor.length
                )
            } finally {
                descriptor.close()
            }
            player.isLooping = shouldLoop
            player.setVolume(0f, 0f)
            player.setSurface(output)
            player.setOnPreparedListener {
                prepared = true
                if (!gameplayPaused && !lifecyclePaused && !released) it.start()
            }
            player.setOnErrorListener { _, _, _ -> true }
            mediaPlayer = player
            player.prepareAsync()
        } catch (_: Exception) {
            mediaPlayer?.release()
            mediaPlayer = null
        }
    }

    data class PlaybackSnapshot(
        val prepared: Boolean,
        val playing: Boolean,
        val positionMs: Int,
        val durationMs: Int
    )

    @Synchronized
    fun playbackSnapshot(): PlaybackSnapshot {
        val player = mediaPlayer
        if (!prepared || player == null || released) {
            return PlaybackSnapshot(false, false, 0, 0)
        }
        return try {
            PlaybackSnapshot(true, player.isPlaying,
                player.currentPosition.coerceAtLeast(0),
                player.duration.coerceAtLeast(0))
        } catch (_: IllegalStateException) {
            PlaybackSnapshot(false, false, 0, 0)
        }
    }

    @Synchronized
    fun pauseForGameplay() {
        gameplayPaused = true
        try {
            if (prepared && mediaPlayer?.isPlaying == true) mediaPlayer?.pause()
        } catch (_: IllegalStateException) { }
    }

    @Synchronized
    fun resumeForGameplay() {
        if (released) return
        gameplayPaused = false
        try {
            if (prepared && !lifecyclePaused && mediaPlayer?.isPlaying == false) mediaPlayer?.start()
        } catch (_: IllegalStateException) { }
    }

    fun pauseForLifecycle() {
        lifecyclePaused = true
        try {
            if (mediaPlayer?.isPlaying == true) mediaPlayer?.pause()
        } catch (_: IllegalStateException) {
            // The player can be transitioning between prepared and released states.
        }
        onPause()
    }

    fun resumeForLifecycle() {
        if (released) return
        onResume()
        lifecyclePaused = false
        try {
            if (prepared && !gameplayPaused && mediaPlayer?.isPlaying == false) mediaPlayer?.start()
        } catch (_: IllegalStateException) {
            // The player is not ready to resume yet; onPrepared will start it.
        }
    }

    fun release() {
        if (released) return
        released = true
        gameplayPaused = true
        lifecyclePaused = true
        onPause()
        try {
            mediaPlayer?.setSurface(null)
            mediaPlayer?.stop()
        } catch (_: IllegalStateException) {
            // A player that has not prepared cannot be stopped.
        }
        mediaPlayer?.release()
        mediaPlayer = null
        prepared = false
        videoSurface?.release()
        videoSurface = null
        surfaceTexture?.setOnFrameAvailableListener(null)
        surfaceTexture?.release()
        surfaceTexture = null
    }

    private fun createExternalTexture(): Int {
        val ids = IntArray(1)
        GLES20.glGenTextures(1, ids, 0)
        GLES20.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, ids[0])
        GLES20.glTexParameteri(
            GLES11Ext.GL_TEXTURE_EXTERNAL_OES,
            GLES20.GL_TEXTURE_MIN_FILTER,
            GLES20.GL_LINEAR
        )
        GLES20.glTexParameteri(
            GLES11Ext.GL_TEXTURE_EXTERNAL_OES,
            GLES20.GL_TEXTURE_MAG_FILTER,
            GLES20.GL_LINEAR
        )
        GLES20.glTexParameteri(
            GLES11Ext.GL_TEXTURE_EXTERNAL_OES,
            GLES20.GL_TEXTURE_WRAP_S,
            GLES20.GL_CLAMP_TO_EDGE
        )
        GLES20.glTexParameteri(
            GLES11Ext.GL_TEXTURE_EXTERNAL_OES,
            GLES20.GL_TEXTURE_WRAP_T,
            GLES20.GL_CLAMP_TO_EDGE
        )
        return ids[0]
    }

    private fun createProgram(vertex: String, fragment: String): Int {
        fun compile(type: Int, source: String): Int {
            val shader = GLES20.glCreateShader(type)
            GLES20.glShaderSource(shader, source)
            GLES20.glCompileShader(shader)
            val status = IntArray(1)
            GLES20.glGetShaderiv(shader, GLES20.GL_COMPILE_STATUS, status, 0)
            check(status[0] == GLES20.GL_TRUE) {
                GLES20.glGetShaderInfoLog(shader)
            }
            return shader
        }

        val vertexShader = compile(GLES20.GL_VERTEX_SHADER, vertex)
        val fragmentShader = compile(GLES20.GL_FRAGMENT_SHADER, fragment)
        val linkedProgram = GLES20.glCreateProgram()
        GLES20.glAttachShader(linkedProgram, vertexShader)
        GLES20.glAttachShader(linkedProgram, fragmentShader)
        GLES20.glLinkProgram(linkedProgram)
        val status = IntArray(1)
        GLES20.glGetProgramiv(linkedProgram, GLES20.GL_LINK_STATUS, status, 0)
        GLES20.glDeleteShader(vertexShader)
        GLES20.glDeleteShader(fragmentShader)
        check(status[0] == GLES20.GL_TRUE) {
            GLES20.glGetProgramInfoLog(linkedProgram)
        }
        return linkedProgram
    }

    private fun floatBuffer(values: FloatArray): FloatBuffer =
        ByteBuffer.allocateDirect(values.size * 4)
            .order(ByteOrder.nativeOrder())
            .asFloatBuffer()
            .apply {
                put(values)
                position(0)
            }

    companion object {
        private const val VERTEX_SHADER = """
            attribute vec4 aPosition;
            attribute vec2 aTexCoord;
            uniform mat4 uTexMatrix;
            varying vec2 vTexCoord;
            void main() {
                gl_Position = aPosition;
                vec4 transformedTexCoord = uTexMatrix * vec4(aTexCoord, 0.0, 1.0);
                vTexCoord = vec2(transformedTexCoord.x, 1.0 - transformedTexCoord.y);
            }
        """

        private const val FRAGMENT_SHADER = """
            #extension GL_OES_EGL_image_external : require
            precision mediump float;
            varying vec2 vTexCoord;
            uniform samplerExternalOES uTexture;
            void main() {
                vec4 color = texture2D(uTexture, vTexCoord);
                float greenDominance = max(color.g - max(color.r, color.b), 0.0);
                float key = smoothstep(0.20, 0.42, greenDominance);
                float alpha = 1.0 - key;
                float spill = greenDominance * key * 0.85;
                vec3 keyed = vec3(
                    color.r,
                    max(color.g - spill, 0.0),
                    color.b
                );
                gl_FragColor = vec4(keyed * alpha, alpha);
            }
        """
    }
}
