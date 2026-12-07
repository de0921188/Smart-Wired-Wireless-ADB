package org.qingcode.smartadb;

import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ActivityInfo;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.content.pm.ShortcutInfo;
import android.content.pm.ShortcutManager;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.drawable.Icon;
import android.net.Uri;
import android.os.Looper;
import android.system.Os;
import java.lang.reflect.Method;
import java.util.Collections;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.LinkedHashSet;

public final class ShortcutInstaller {
    private static final String MODULE_ID = "smart_wired_wireless_adb";
    private static final String SHORTCUT_ID = "module_webui_" + MODULE_ID;
    private static final String LABEL = "Smart Wired & Wireless ADB";
    private static final String[] MANAGERS = {
        "com.resukisu.resukisu",
        "me.weishu.kernelsu",
        "com.rifsxd.ksunext"
    };

    public static void main(String[] args) {
        try {
            if (android.os.Process.myUid() != 0) {
                throw new IllegalStateException("Root execution is required");
            }
            // ShortcutService accepts system callers acting for a package.
            // Drop root before making the privileged framework request.
            Os.setuid(1000);
            Looper.prepareMainLooper();
            Class<?> threadClass = Class.forName("android.app.ActivityThread");
            Object thread = threadClass.getDeclaredMethod("systemMain").invoke(null);
            Method getContext = threadClass.getDeclaredMethod("getSystemContext");
            getContext.setAccessible(true);
            Context system = (Context) getContext.invoke(thread);
            String action = args.length == 0 ? "ensure" : args[0];
            if ("packages".equals(action)) {
                PackageManager pm = system.getPackageManager();
                Intent launcher = new Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER);
                java.util.TreeMap<String, String> apps = new java.util.TreeMap<>();
                for (android.content.pm.ResolveInfo row : pm.queryIntentActivities(launcher, 0)) {
                    String pkg = row.activityInfo.packageName;
                    String label = String.valueOf(row.loadLabel(pm)).replaceAll("[\\p{Cntrl}]", " ");
                    apps.put(pkg, label);
                }
                for (java.util.Map.Entry<String, String> app : apps.entrySet()) {
                    System.out.println(app.getKey() + "\t" + app.getValue());
                }
                return;
            }
            retireIncorrectGalleryShortcut(system);
            for (String manager : discoverManagers(system)) {
                Context context;
                ActivityInfo webUi;
                try {
                    context = system.createPackageContext(manager, Context.CONTEXT_IGNORE_SECURITY);
                    webUi = findWebUi(context, manager);
                    if (webUi == null) {
                        continue;
                    }
                } catch (PackageManager.NameNotFoundException missing) {
                    continue;
                }
                ShortcutManager shortcuts = context.getSystemService(ShortcutManager.class);
                if ("remove".equals(action)) {
                    shortcuts.disableShortcuts(Collections.singletonList(SHORTCUT_ID));
                    shortcuts.removeDynamicShortcuts(Collections.singletonList(SHORTCUT_ID));
                    System.out.println("STATUS REMOVED " + manager);
                    System.exit(0);
                }
                boolean pinned = false;
                for (ShortcutInfo existing : shortcuts.getPinnedShortcuts()) {
                    if (SHORTCUT_ID.equals(existing.getId()) && existing.isEnabled()) {
                        pinned = true;
                        break;
                    }
                }
                if ("status".equals(action)) {
                    System.out.println("STATUS " + (pinned ? "PINNED " : "MISSING ") + manager);
                    System.exit(0);
                }
                shortcuts.enableShortcuts(Collections.singletonList(SHORTCUT_ID));
                Intent launch = new Intent(Intent.ACTION_VIEW)
                    .setComponent(new ComponentName(manager, webUi.name))
                    .setData(Uri.parse("kernelsu://webui/" + MODULE_ID + "?id=" + MODULE_ID))
                    .putExtra("id", MODULE_ID)
                    .putExtra("name", LABEL)
                    .putExtra("from_webui_shortcut", true)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
                ShortcutInfo shortcut = new ShortcutInfo.Builder(context, SHORTCUT_ID)
                    .setShortLabel(LABEL)
                    .setLongLabel(LABEL)
                    .setIntent(launch)
                    .setIcon(createIcon())
                    .build();
                if (pinned) {
                    shortcuts.updateShortcuts(Collections.singletonList(shortcut));
                    System.out.println("STATUS PINNED " + manager);
                } else if (shortcuts.isRequestPinShortcutSupported()) {
                    boolean accepted = shortcuts.requestPinShortcut(shortcut, null);
                    System.out.println("STATUS " + (accepted ? "REQUESTED " : "REJECTED ") + manager);
                    if (!accepted) {
                        System.exit(1);
                    }
                } else {
                    throw new IllegalStateException("Launcher does not support pinned shortcuts");
                }
                System.exit(0);
            }
            System.err.println("SHORTCUT_ERROR SHORTCUT_MANAGER_NOT_FOUND");
            throw new IllegalStateException("No enabled KernelSU WebUI activity found");
        } catch (Throwable error) {
            error.printStackTrace(System.err);
            System.exit(1);
        }
    }

    private static void retireIncorrectGalleryShortcut(Context system) {
        // An early compatibility build mistook Glance's generic WebUiActivity
        // for a manager. Retire only the shortcut created by that build.
        try {
            Context gallery = system.createPackageContext(
                "com.miui.android.fashiongallery", Context.CONTEXT_IGNORE_SECURITY);
            ShortcutManager shortcuts = gallery.getSystemService(ShortcutManager.class);
            for (ShortcutInfo shortcut : shortcuts.getPinnedShortcuts()) {
                Intent intent = shortcut.getIntent();
                ComponentName component = intent == null ? null : intent.getComponent();
                if (SHORTCUT_ID.equals(shortcut.getId()) && component != null
                        && "glance.ui.sdk.webUi.WebUiActivity".equals(component.getClassName())
                        && intent.getData() != null
                        && ("kernelsu://webui/" + MODULE_ID + "?id=" + MODULE_ID)
                            .equals(intent.getData().toString())) {
                    shortcuts.disableShortcuts(Collections.singletonList(SHORTCUT_ID));
                    shortcuts.removeDynamicShortcuts(Collections.singletonList(SHORTCUT_ID));
                }
            }
        } catch (PackageManager.NameNotFoundException missing) {
            // Gallery is optional.
        } catch (RuntimeException error) {
            System.err.println("Unable to retire the old incorrect shortcut: " + error);
        }
    }

    private static List<String> discoverManagers(Context system) {
        LinkedHashSet<String> candidates = new LinkedHashSet<>();
        Collections.addAll(candidates, MANAGERS);
        List<String> discovered = new ArrayList<>();
        PackageManager packages = system.getPackageManager();
        for (PackageInfo installed : packages.getInstalledPackages(PackageManager.GET_ACTIVITIES)) {
            if (installed.activities == null || !installed.applicationInfo.enabled) {
                continue;
            }
            for (ActivityInfo activity : installed.activities) {
                if (activity.enabled
                        && activity.name.toLowerCase(Locale.ROOT).endsWith(".ui.webui.webuiactivity")) {
                    discovered.add(installed.packageName);
                    break;
                }
            }
        }
        Collections.sort(discovered);
        candidates.addAll(discovered);
        return new ArrayList<>(candidates);
    }

    private static ActivityInfo findWebUi(Context context, String manager)
            throws PackageManager.NameNotFoundException {
        PackageInfo info = context.getPackageManager().getPackageInfo(
            manager, PackageManager.GET_ACTIVITIES);
        if (info.activities != null) {
            for (ActivityInfo activity : info.activities) {
                if (activity.name.toLowerCase(Locale.ROOT).endsWith(".ui.webui.webuiactivity")
                        && activity.enabled && info.applicationInfo.enabled) {
                    return activity;
                }
            }
        }
        return null;
    }

    private static Icon createIcon() {
        Bitmap bitmap = Bitmap.createBitmap(192, 192, Bitmap.Config.ARGB_8888);
        Canvas canvas = new Canvas(bitmap);
        Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
        paint.setColor(Color.rgb(0, 79, 104));
        canvas.drawRoundRect(0, 0, 192, 192, 42, 42, paint);
        paint.setColor(Color.rgb(195, 239, 255));
        paint.setStrokeWidth(12);
        paint.setStrokeCap(Paint.Cap.ROUND);
        canvas.drawLine(96, 145, 96, 50, paint);
        canvas.drawLine(96, 116, 54, 84, paint);
        canvas.drawLine(54, 84, 54, 60, paint);
        canvas.drawLine(96, 100, 138, 76, paint);
        canvas.drawLine(138, 76, 138, 54, paint);
        canvas.drawCircle(54, 57, 11, paint);
        canvas.drawRect(128, 44, 148, 64, paint);
        canvas.drawCircle(96, 147, 16, paint);
        Path arrow = new Path();
        arrow.moveTo(96, 33);
        arrow.lineTo(81, 56);
        arrow.lineTo(111, 56);
        arrow.close();
        canvas.drawPath(arrow, paint);
        return Icon.createWithBitmap(bitmap);
    }
}
