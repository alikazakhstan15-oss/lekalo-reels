package dev.source2lab.prototype;

import android.app.Activity;
import android.app.ActivityManager;
import android.app.AlertDialog;
import android.app.ApplicationExitInfo;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Typeface;
import android.os.BatteryManager;
import android.os.Build;
import android.os.Bundle;
import android.os.Environment;
import android.os.Handler;
import android.os.Looper;
import android.os.PowerManager;
import android.os.StatFs;
import android.view.Display;
import android.view.Gravity;
import android.view.MotionEvent;
import android.view.Surface;
import android.view.SurfaceHolder;
import android.view.SurfaceView;
import android.view.View;
import android.view.WindowManager;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;
import java.io.File;
import java.io.FileOutputStream;
import java.io.PrintWriter;
import java.io.StringWriter;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayDeque;
import java.util.List;
import java.util.Locale;

/** Экран прототипа: поверхность Vulkan, счётчик FPS и кнопки диагностики. Вся графика и физика - в C++. */
public final class MainActivity extends Activity implements SurfaceHolder.Callback {
    static { System.loadLibrary("source2lab"); }
    private static native void nativeInit(String crashFile);
    private static native void nativeStart(Surface surface);
    private static native void nativeStop();
    private static native void nativeTouch(int action, int id, float x, float y);
    private static native void nativeViewSize(int w, int h);
    private static native void nativeJump();
    private static native void nativeSetLoad(int instances);
    private static native void nativeSetVsync(boolean on);
    private static native float[] nativeStats();
    private static native byte[] nativeInfo(int what);
    private static native byte[] nativeProbe();

    private static final int[] LOADS = {0, 1000, 5000, 20000, 60000};
    private static final int HISTORY_SECONDS = 600;

    private final Handler ui = new Handler(Looper.getMainLooper());
    private final ArrayDeque<String> history = new ArrayDeque<>();
    private TextView hud;
    private Button loadButton, vsyncButton;
    private StickView stick;
    private File nativeCrash, javaCrash;
    private volatile String probe = "Проверка ещё выполняется, откройте отчёт через пару секунд.\n";
    private String previousCrash = "";
    private int load;
    private boolean vsync = true;
    private long started;

    private final Runnable tick = new Runnable() {
        @Override public void run() { updateHud(); ui.postDelayed(this, 1000); }
    };

    @Override protected void onCreate(Bundle state) {
        super.onCreate(state);
        nativeCrash = new File(getFilesDir(), "crash-native.txt");
        javaCrash = new File(getFilesDir(), "crash-java.txt");
        previousCrash = take(nativeCrash) + take(javaCrash);
        nativeInit(nativeCrash.getAbsolutePath());
        final Thread.UncaughtExceptionHandler system = Thread.getDefaultUncaughtExceptionHandler();
        Thread.setDefaultUncaughtExceptionHandler((thread, error) -> {
            StringWriter w = new StringWriter();
            error.printStackTrace(new PrintWriter(w));
            try (FileOutputStream out = new FileOutputStream(javaCrash)) {
                out.write(w.toString().getBytes(StandardCharsets.UTF_8));
            } catch (Exception ignored) { }
            if (system != null) system.uncaughtException(thread, error);
        });

        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        useFastestRefreshRate();
        started = System.currentTimeMillis();
        setContentView(buildUi());
        new Thread(() -> probe = text(nativeProbe()), "probe").start();
        if (!previousCrash.isEmpty()) {
            new AlertDialog.Builder(this).setTitle("В прошлый раз был сбой")
                .setMessage("Данные о нём сохранены и попадут в отчёт.")
                .setPositiveButton("Показать отчёт", (d, w) -> showReport())
                .setNegativeButton("Закрыть", null).show();
        }
    }

    private View buildUi() {
        FrameLayout root = new FrameLayout(this);
        SurfaceView surface = new SurfaceView(this);
        surface.getHolder().addCallback(this);
        root.addView(surface);
        stick = new StickView(this);
        root.addView(stick);

        hud = new TextView(this);
        hud.setTypeface(Typeface.MONOSPACE);
        hud.setTextSize(12);
        hud.setTextColor(Color.WHITE);
        hud.setBackgroundColor(0x90000000);
        hud.setPadding(dp(8), dp(4), dp(8), dp(4));
        hud.setText("Запуск Vulkan…");
        FrameLayout.LayoutParams h = wrap(Gravity.TOP | Gravity.START);
        h.leftMargin = dp(40);
        root.addView(hud, h);

        LinearLayout bar = new LinearLayout(this);
        loadButton = button(bar, "Нагрузка: 0", v -> {
            load = (load + 1) % LOADS.length;
            nativeSetLoad(LOADS[load]);
            loadButton.setText("Нагрузка: " + LOADS[load]);
        });
        vsyncButton = button(bar, "VSync: вкл", v -> {
            vsync = !vsync;
            nativeSetVsync(vsync);
            vsyncButton.setText(vsync ? "VSync: вкл" : "VSync: выкл");
        });
        button(bar, "Отчёт", v -> showReport());
        FrameLayout.LayoutParams b = wrap(Gravity.TOP | Gravity.END);
        b.rightMargin = dp(40);
        root.addView(bar, b);

        LinearLayout jump = new LinearLayout(this);
        button(jump, "Прыжок", v -> { }).setOnTouchListener((v, e) -> {   // по касанию, а не по отпусканию
            if (e.getActionMasked() == MotionEvent.ACTION_DOWN) nativeJump();
            return false;
        });
        FrameLayout.LayoutParams j = wrap(Gravity.BOTTOM | Gravity.END);
        j.rightMargin = dp(60);
        j.bottomMargin = dp(50);
        root.addView(jump, j);
        return root;
    }

    private Button button(LinearLayout parent, String label, View.OnClickListener action) {
        Button b = new Button(this);
        b.setText(label);
        b.setAllCaps(false);
        b.setAlpha(0.8f);
        b.setOnClickListener(action);
        parent.addView(b);
        return b;
    }

    private static FrameLayout.LayoutParams wrap(int gravity) {
        return new FrameLayout.LayoutParams(FrameLayout.LayoutParams.WRAP_CONTENT, FrameLayout.LayoutParams.WRAP_CONTENT, gravity);
    }

    private int dp(float v) { return Math.round(v * getResources().getDisplayMetrics().density); }

    @SuppressWarnings("deprecation")
    private void useFastestRefreshRate() {
        Display display = getWindowManager().getDefaultDisplay();
        Display.Mode best = display.getMode();
        for (Display.Mode m : display.getSupportedModes()) {
            if (m.getPhysicalWidth() == best.getPhysicalWidth() && m.getPhysicalHeight() == best.getPhysicalHeight()
                    && m.getRefreshRate() > best.getRefreshRate()) best = m;
        }
        WindowManager.LayoutParams p = getWindow().getAttributes();
        p.preferredDisplayModeId = best.getModeId();
        getWindow().setAttributes(p);
    }

    @SuppressWarnings("deprecation")
    @Override public void onWindowFocusChanged(boolean focused) {
        super.onWindowFocusChanged(focused);
        if (focused) {
            getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN
                | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
                | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
        } else {
            nativeTouch(3, 0, 0, 0);   // диалог перехватил касания: отпускаем стик
        }
    }

    @Override protected void onResume() { super.onResume(); ui.post(tick); }
    @Override protected void onPause() { ui.removeCallbacks(tick); nativeTouch(3, 0, 0, 0); stick.release(); super.onPause(); }

    @Override public void surfaceCreated(SurfaceHolder holder) { nativeStart(holder.getSurface()); }
    @Override public void surfaceChanged(SurfaceHolder holder, int format, int w, int h) { nativeViewSize(w, h); }
    @Override public void surfaceDestroyed(SurfaceHolder holder) { nativeStop(); }   // ждёт завершения потока рендера

    // ---- Диагностика ----

    private void updateHud() {
        String error = text(nativeInfo(0));
        if (!error.isEmpty()) { hud.setText("ОШИБКА VULKAN\n" + error); return; }
        float[] s = nativeStats();
        if (s == null || s[0] == 0) return;
        PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
        int thermal = Build.VERSION.SDK_INT >= 29 ? pm.getCurrentThermalStatus() : -1;
        float battery = batteryTemperature();
        String gpu = s[5] < 0 ? "нет данных" : String.format(Locale.ROOT, "%.2f мс", s[5]);
        hud.setText(String.format(Locale.ROOT,
            "FPS %.0f   1%% low %.0f\nкадр %.1f мс  макс %.1f\nCPU %.2f мс  GPU %s\n%.0fx%.0f  вызовов %.0f  тр. %.0fк\n%s  %.1f°C  %s",
            s[0], s[1], s[2], s[3], s[4], gpu, s[6], s[7], s[8], s[9] / 1000, text(nativeInfo(2)), battery, thermalName(thermal)));
        history.add(String.format(Locale.ROOT, "%d;%.1f;%.1f;%.2f;%.2f;%.2f;%.0f;%.1f;%d",
            (System.currentTimeMillis() - started) / 1000, s[0], s[1], s[3], s[4], s[5], s[8], battery, thermal));
        if (history.size() > HISTORY_SECONDS) history.remove();
    }

    private float batteryTemperature() {
        Intent i = registerReceiver(null, new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
        return i == null ? 0 : i.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0) / 10f;
    }

    private static String thermalName(int status) {
        String[] names = {"нагрев: нет", "нагрев: слабый", "нагрев: средний", "нагрев: сильный", "нагрев: критический", "нагрев: авария", "нагрев: отключение"};
        return status >= 0 && status < names.length ? names[status] : "";
    }

    private String buildReport() {
        StringBuilder r = new StringBuilder("Отчёт Source2 Lab ");
        try { r.append(getPackageManager().getPackageInfo(getPackageName(), 0).versionName); } catch (Exception ignored) { }
        r.append("\n\n").append(probe);
        StatFs fs = new StatFs(Environment.getDataDirectory().getPath());
        double free = fs.getAvailableBytes() / 1e9;
        r.append("\n[Устройство]\n").append(Build.MANUFACTURER).append(' ').append(Build.MODEL)
            .append(", Android ").append(Build.VERSION.RELEASE).append(" (API ").append(Build.VERSION.SDK_INT).append(")\n");
        if (Build.VERSION.SDK_INT >= 31) r.append("чип: ").append(Build.SOC_MANUFACTURER).append(' ').append(Build.SOC_MODEL).append('\n');
        r.append(String.format(Locale.ROOT, "свободно: %.1f ГБ (Linux-сборка CS2 занимает около 71 ГБ)%n", free));
        r.append("\n[Сбои]\n").append(previousCrash.isEmpty() ? "в прошлом запуске не было\n" : previousCrash);
        if (Build.VERSION.SDK_INT >= 30) {
            ActivityManager am = (ActivityManager) getSystemService(Context.ACTIVITY_SERVICE);
            List<ApplicationExitInfo> exits = am.getHistoricalProcessExitReasons(getPackageName(), 0, 5);
            for (ApplicationExitInfo e : exits)
                r.append("завершение: причина ").append(e.getReason()).append(", код ").append(e.getStatus()).append(", ").append(e.getDescription()).append('\n');
        }
        r.append("\n[Производительность, раз в секунду, последние 10 минут]\nсек;fps;1%low;макс_мс;cpu_мс;gpu_мс;вызовов;батарея_C;нагрев\n");
        for (String line : history) r.append(line).append('\n');
        return r.toString();
    }

    private void showReport() {
        String report = buildReport();
        new AlertDialog.Builder(this).setTitle("Отчёт").setMessage(report)
            .setPositiveButton("Отправить", (d, w) -> startActivity(Intent.createChooser(
                new Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, report), "Отправить отчёт")))
            .setNeutralButton("Копировать", (d, w) -> ((ClipboardManager) getSystemService(Context.CLIPBOARD_SERVICE))
                .setPrimaryClip(ClipData.newPlainText("Source2 Lab", report)))
            .setNegativeButton("Закрыть", null).show();
    }

    private static String text(byte[] b) { return b == null ? "" : new String(b, StandardCharsets.UTF_8); }

    private static String take(File f) {
        if (!f.exists()) return "";
        try { return text(Files.readAllBytes(f.toPath())) + "\n"; }
        catch (Exception e) { return ""; }
        finally { f.delete(); }
    }

    /** Ловит касания и рисует стик. Логика стика живёт в C++ (game.cpp), здесь только картинка. */
    private static final class StickView extends View {
        private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        private int id = -1;
        private float x0, y0, x, y;

        StickView(Context c) { super(c); paint.setColor(0x60FFFFFF); }

        void release() { id = -1; invalidate(); }

        @SuppressWarnings("ClickableViewAccessibility")
        @Override public boolean onTouchEvent(MotionEvent e) {
            int i = e.getActionIndex(), pid = e.getPointerId(i);
            switch (e.getActionMasked()) {
                case MotionEvent.ACTION_DOWN: case MotionEvent.ACTION_POINTER_DOWN:
                    nativeTouch(0, pid, e.getX(i), e.getY(i));
                    if (id < 0 && e.getX(i) < getWidth() * 0.45f) { id = pid; x0 = x = e.getX(i); y0 = y = e.getY(i); }
                    break;
                case MotionEvent.ACTION_MOVE:
                    for (int k = 0; k < e.getPointerCount(); k++) {
                        nativeTouch(1, e.getPointerId(k), e.getX(k), e.getY(k));
                        if (e.getPointerId(k) == id) { x = e.getX(k); y = e.getY(k); }
                    }
                    break;
                case MotionEvent.ACTION_UP: case MotionEvent.ACTION_POINTER_UP:
                    nativeTouch(2, pid, e.getX(i), e.getY(i));
                    if (pid == id) id = -1;
                    break;
                case MotionEvent.ACTION_CANCEL:
                    nativeTouch(3, 0, 0, 0);
                    id = -1;
                    break;
                default: break;
            }
            invalidate();
            return true;
        }

        @Override protected void onDraw(Canvas c) {
            if (id < 0) return;
            float r = getHeight() * 0.16f, dx = x - x0, dy = y - y0, len = (float) Math.hypot(dx, dy);
            if (len > r) { dx *= r / len; dy *= r / len; }
            c.drawCircle(x0, y0, r, paint);
            c.drawCircle(x0 + dx, y0 + dy, r * 0.4f, paint);
        }
    }
}
