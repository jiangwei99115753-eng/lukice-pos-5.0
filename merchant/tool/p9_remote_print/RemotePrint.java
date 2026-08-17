import android.content.Context;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.os.IBinder;
import android.os.Looper;

import java.io.File;
import java.lang.reflect.Constructor;
import java.lang.reflect.Method;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;

/**
 * No-install P9 print probe: adb push dex → app_process.
 * Binds system service ThermalPrinter (same path as Lukice POS).
 */
public final class RemotePrint {
    private static final String SERVICE = "ThermalPrinter";
    private static final String MANAGER = "com.common.sdk.thermalprinter.ThermalPrinterServiceManager";
    private static final String IFACE = "com.common.sdk.thermalprinter.IThermalPrinterService";
    private static final String STUB = "com.common.sdk.thermalprinter.IThermalPrinterService$Stub";

    public static void main(String[] args) {
        try {
            Looper.prepareMainLooper();
            Class<?> atClass = Class.forName("android.app.ActivityThread");
            Object at = atClass.getMethod("systemMain").invoke(null);
            Context ctx = (Context) atClass.getMethod("getSystemContext").invoke(at);

            int fontSize = 3;
            int gray = 7;
            int walk = 24;
            Integer lineSpace = null;
            int enlargeW = 1;
            int enlargeH = 1;
            int emW = 1;
            int emH = 2;
            boolean withLogo = false;
            int logoMaxW = 96;
            int cols = 0; // 0 = auto from font
            String text = null;
            String textFile = null;
            String logoFile = null;

            for (int i = 0; i < args.length; i++) {
                String a = args[i];
                if ("--font".equals(a) && i + 1 < args.length) fontSize = Integer.parseInt(args[++i]);
                else if ("--gray".equals(a) && i + 1 < args.length) gray = Integer.parseInt(args[++i]);
                else if ("--walk".equals(a) && i + 1 < args.length) walk = Integer.parseInt(args[++i]);
                else if ("--line-space".equals(a) && i + 1 < args.length) lineSpace = Integer.parseInt(args[++i]);
                else if ("--enlarge".equals(a) && i + 1 < args.length) {
                    String[] p = args[++i].split("x");
                    enlargeW = Integer.parseInt(p[0]);
                    enlargeH = Integer.parseInt(p[1]);
                } else if ("--em".equals(a) && i + 1 < args.length) {
                    String[] p = args[++i].split("x");
                    emW = Integer.parseInt(p[0]);
                    emH = Integer.parseInt(p[1]);
                } else if ("--cols".equals(a) && i + 1 < args.length) cols = Integer.parseInt(args[++i]);
                else if ("--text".equals(a) && i + 1 < args.length) text = args[++i].replace("\\n", "\n");
                else if ("--file".equals(a) && i + 1 < args.length) textFile = args[++i];
                else if ("--logo".equals(a) && i + 1 < args.length) {
                    withLogo = true;
                    logoFile = args[++i];
                } else if ("--logo-w".equals(a) && i + 1 < args.length) logoMaxW = Integer.parseInt(args[++i]);
                else if ("--help".equals(a) || "-h".equals(a)) {
                    System.out.println(
                        "RemotePrint --font 3 [--cols N] [--line-space N] [--gray 7] [--walk 24] "
                            + "[--enlarge 1x1] [--em 1x2] [--file path|--text ...] [--logo path] [--logo-w 96]"
                    );
                    return;
                }
            }

            if (cols <= 0) {
                // Empirically on P9 58mm: size1≈32, size2≈24, size3≈20, size4≈16
                cols = fontSize <= 1 ? 32 : fontSize == 2 ? 24 : fontSize == 3 ? 20 : 16;
            }

            if (textFile != null) {
                text = new String(Files.readAllBytes(new File(textFile).toPath()), StandardCharsets.UTF_8);
            }
            if (text == null || text.trim().isEmpty()) {
                text = sampleReceipt(cols);
            }

            usbPowerOptional();
            Object[] pair = resolveManager(ctx);
            Object manager = pair[0];
            Class<?> managerClass = (Class<?>) pair[1];

            invokeNoArg(manager, managerClass, "start");
            try {
                invokeNoArg(manager, managerClass, "reset");
                invokeInt(manager, managerClass, "setGray", gray);
                invokeInt(manager, managerClass, "setChinese", 1);
                if (lineSpace != null) invokeInt(manager, managerClass, "setLineSpace", lineSpace);

                if (withLogo && logoFile != null) {
                    printLogo(manager, managerClass, logoFile, logoMaxW);
                }

                // Structured print: centered brand / bold merchant / body.
                printStructured(manager, managerClass, text, fontSize, enlargeW, enlargeH, emW, emH);
                invokeInt(manager, managerClass, "walkPaper", walk);
                System.out.println(
                    "PRINT_OK font=" + fontSize + " cols=" + cols
                        + " enlarge=" + enlargeW + "x" + enlargeH
                        + " em=" + emW + "x" + emH
                        + " chars=" + text.length()
                );
            } finally {
                try {
                    invokeNoArg(manager, managerClass, "stop");
                } catch (Throwable ignored) {
                }
            }
        } catch (Throwable t) {
            t.printStackTrace(System.err);
            Throwable c = t;
            while (c.getCause() != null) c = c.getCause();
            System.out.println("PRINT_FAIL:" + c);
            System.exit(1);
        }
    }

    private static String sampleReceipt(int cols) {
        String now = new SimpleDateFormat("MM-dd HH:mm", Locale.US).format(new Date());
        String sep = repeat('-', cols);
        return ""
            + "<<C>>LUKICE POS\n"
            + "<<EM>>\n"
            + "Luckie Tour&Service\n"
            + "Tel: 99115753\n"
            + "<<EM/>>\n"
            + sep + "\n"
            + "SALE TEST " + now + "\n"
            + "Kayaking\n"
            + lr(" x1", "100,000", cols) + "\n"
            + lr("TOTAL", "100,000 LAK", cols) + "\n"
            + "Pay: Cash\n"
            + "<<C>>Thank you!\n";
    }

    private static String repeat(char c, int n) {
        StringBuilder sb = new StringBuilder(n);
        for (int i = 0; i < n; i++) sb.append(c);
        return sb.toString();
    }

    private static String lr(String left, String right, int width) {
        int gap = width - left.length() - right.length();
        if (gap <= 0) return left + " " + right;
        StringBuilder sb = new StringBuilder(width);
        sb.append(left);
        for (int i = 0; i < gap; i++) sb.append(' ');
        sb.append(right);
        return sb.toString();
    }

    private static void printStructured(
        Object manager,
        Class<?> managerClass,
        String text,
        int fontSize,
        int enlargeW,
        int enlargeH,
        int emW,
        int emH
    ) throws Exception {
        Method addString = managerClass.getMethod("addString", String.class);
        Method printString = managerClass.getMethod("printString");
        String[] lines = text.replace("\r\n", "\n").replace('\r', '\n').split("\n", -1);
        boolean inEm = false;
        StringBuilder buf = new StringBuilder();

        for (String line : lines) {
            if ("<<EM>>".equals(line.trim())) {
                flushSegment(manager, managerClass, addString, printString, buf, false, fontSize, enlargeW, enlargeH);
                inEm = true;
                continue;
            }
            if ("<<EM/>>".equals(line.trim())) {
                flushSegment(manager, managerClass, addString, printString, buf, true, fontSize, emW, emH);
                inEm = false;
                continue;
            }
            if (line.startsWith("<<C>>")) {
                flushSegment(manager, managerClass, addString, printString, buf, inEm, fontSize,
                    inEm ? emW : enlargeW, inEm ? emH : enlargeH);
                String payload = line.substring(5);
                applyStyle(manager, managerClass, /*center*/ true, /*bold*/ false, fontSize, enlargeW, enlargeH);
                addString.invoke(manager, payload + "\n");
                printString.invoke(manager);
                continue;
            }
            buf.append(line).append('\n');
        }
        flushSegment(manager, managerClass, addString, printString, buf, inEm, fontSize,
            inEm ? emW : enlargeW, inEm ? emH : enlargeH);
        // restore
        applyStyle(manager, managerClass, false, false, fontSize, enlargeW, enlargeH);
    }

    private static void flushSegment(
        Object manager,
        Class<?> managerClass,
        Method addString,
        Method printString,
        StringBuilder buf,
        boolean emphasis,
        int fontSize,
        int ew,
        int eh
    ) throws Exception {
        if (buf.length() == 0) return;
        String body = buf.toString();
        buf.setLength(0);
        if (emphasis) {
            // One line at a time so setBold sticks (batch buffer often prints non-bold on P9).
            for (String ln : body.split("\n", -1)) {
                String t = ln.trim();
                if (t.isEmpty()) continue;
                applyStyle(manager, managerClass, true, true, fontSize, ew, eh);
                addString.invoke(manager, t + "\n");
                printString.invoke(manager);
            }
            return;
        }
        applyStyle(manager, managerClass, false, false, fontSize, ew, eh);
        addString.invoke(manager, body);
        printString.invoke(manager);
    }

    private static void applyStyle(
        Object manager,
        Class<?> managerClass,
        boolean center,
        boolean bold,
        int fontSize,
        int ew,
        int eh
    ) {
        invokeInt(manager, managerClass, "setAlgin", center ? 1 : 0);
        invokeBold(manager, managerClass, bold);
        invokeInt(manager, managerClass, "setFontSize", fontSize);
        // Emphasis: slight width enlarge reads as "bold" without much extra length.
        if (bold && ew <= 1 && eh <= 1) {
            invokeEnlarge(manager, managerClass, 2, 1);
        } else {
            invokeEnlarge(manager, managerClass, ew, eh);
        }
    }

    private static void invokeBold(Object manager, Class<?> managerClass, boolean bold) {
        Method mBool = find(managerClass, "setBold", boolean.class);
        if (mBool != null) {
            try {
                mBool.invoke(manager, bold);
                return;
            } catch (Throwable ignored) {
            }
        }
        invokeInt(manager, managerClass, "setBold", bold ? 1 : 0);
    }

    private static Object[] resolveManager(Context ctx) throws Exception {
        Class<?> sm = Class.forName("android.os.ServiceManager");
        IBinder binder = (IBinder) sm.getMethod("getService", String.class).invoke(null, SERVICE);
        if (binder == null) throw new IllegalStateException("ThermalPrinter unavailable");
        Class<?> stub = Class.forName(STUB);
        Object service = stub.getMethod("asInterface", IBinder.class).invoke(null, binder);
        Class<?> iface = Class.forName(IFACE);
        Class<?> mgrClz = Class.forName(MANAGER);
        Constructor<?> ctor = mgrClz.getConstructor(Context.class, iface);
        Object mgr = ctor.newInstance(ctx, service);
        return new Object[] {mgr, mgrClz};
    }

    private static void usbPowerOptional() {
        try {
            Class<?> sm = Class.forName("android.os.ServiceManager");
            IBinder binder = (IBinder) sm.getMethod("getService", String.class).invoke(null, "PowerControl");
            if (binder == null) return;
            Class<?> stub = Class.forName("com.common.sdk.power.IPowerControlService$Stub");
            Object svc = stub.getMethod("asInterface", IBinder.class).invoke(null, binder);
            svc.getClass().getMethod("usbPower", int.class).invoke(svc, 1);
            Thread.sleep(200);
        } catch (Throwable ignored) {
        }
    }

    private static void printLogo(Object manager, Class<?> managerClass, String path, int maxW) {
        try {
            byte[] png = Files.readAllBytes(new File(path).toPath());
            Bitmap raw = BitmapFactory.decodeByteArray(png, 0, png.length);
            if (raw == null) {
                System.err.println("logo decode failed");
                return;
            }
            Bitmap scaled = raw;
            if (raw.getWidth() > maxW) {
                int h = Math.max(1, (int) (raw.getHeight() * (maxW / (float) raw.getWidth())));
                scaled = Bitmap.createScaledBitmap(raw, maxW, h, true);
            }
            Bitmap mono = toMono(scaled);
            invokeInt(manager, managerClass, "setAlgin", 1);
            Method m = find(managerClass, "printLogo", Bitmap.class, boolean.class);
            if (m != null) {
                m.invoke(manager, mono, false);
                System.out.println("logo via printLogo(Bitmap,boolean)");
            } else {
                m = find(managerClass, "printLogo", Bitmap.class);
                if (m != null) {
                    m.invoke(manager, mono);
                    System.out.println("logo via printLogo(Bitmap)");
                } else {
                    System.err.println("no printLogo method");
                }
            }
            invokeInt(manager, managerClass, "setAlgin", 0);
        } catch (Throwable t) {
            System.err.println("logo skip: " + t);
        }
    }

    private static Bitmap toMono(Bitmap src) {
        int w = src.getWidth();
        int h = src.getHeight();
        Bitmap out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888);
        int[] px = new int[w * h];
        src.getPixels(px, 0, w, 0, 0, w, h);
        long sum = 0;
        int count = 0;
        for (int c : px) {
            int a = (c >>> 24) & 0xff;
            if (a < 32) continue;
            int r = (c >> 16) & 0xff;
            int g = (c >> 8) & 0xff;
            int b = c & 0xff;
            sum += (r * 30 + g * 59 + b * 11) / 100;
            count++;
        }
        boolean invert = count > 0 && (sum / count) < 140;
        for (int i = 0; i < px.length; i++) {
            int c = px[i];
            int a = (c >>> 24) & 0xff;
            if (a < 32) {
                px[i] = 0xffffffff;
                continue;
            }
            int r = (c >> 16) & 0xff;
            int g = (c >> 8) & 0xff;
            int b = c & 0xff;
            int lum = (r * 30 + g * 59 + b * 11) / 100;
            boolean black = invert ? lum >= 90 : lum < 160;
            px[i] = black ? 0xff000000 : 0xffffffff;
        }
        out.setPixels(px, 0, w, 0, 0, w, h);
        return out;
    }

    private static void invokeEnlarge(Object target, Class<?> clazz, int w, int h) {
        Method m = find(clazz, "enlargeFontSize", int.class, int.class);
        if (m != null) {
            try {
                m.invoke(target, w, h);
            } catch (Throwable ignored) {
            }
        }
    }

    private static void invokeNoArg(Object target, Class<?> clazz, String name) throws Exception {
        clazz.getMethod(name).invoke(target);
    }

    private static void invokeInt(Object target, Class<?> clazz, String name, int value) {
        Method m = find(clazz, name, int.class);
        if (m == null) return;
        try {
            m.invoke(target, value);
        } catch (Throwable ignored) {
        }
    }

    private static Method find(Class<?> clazz, String name, Class<?>... types) {
        try {
            return clazz.getMethod(name, types);
        } catch (NoSuchMethodException e) {
            return null;
        }
    }
}
