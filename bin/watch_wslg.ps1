# WSLg のウィンドウ（msrdc.exe の RAIL_WINDOW）の位置を調べ、動いて止まったものを1行ずつ出力する
# bin/watch_wslg.py が起動して出力を読む。出力の形式は次のとおり
#   w <hwnd> <仮想画面の左端> <上端> <左> <上> <幅> <高さ> <タイトル（UTF-8 の base64）>
#   x <hwnd>    窓が閉じた（または最小化した、隠れた）
# 標準入力が閉じたら（読む側が終了したら）終了する

# 出力をパイプにつなぐと、進行状況が CLIXML で標準エラーに出るので止める
$ProgressPreference = 'SilentlyContinue'

Add-Type -TypeDefinition @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public static class WslgWindows
{
    delegate bool EnumWindowsProc(IntPtr hwnd, IntPtr lParam);

    [StructLayout(LayoutKind.Sequential)]
    struct RECT { public int Left, Top, Right, Bottom; }

    [DllImport("user32.dll")] static extern bool EnumWindows(EnumWindowsProc proc, IntPtr lParam);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr hwnd, StringBuilder name, int size);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr hwnd, StringBuilder text, int size);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr hwnd);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr hwnd, out RECT rect);
    [DllImport("user32.dll")] static extern int GetSystemMetrics(int index);
    [DllImport("user32.dll")] static extern short GetAsyncKeyState(int key);
    [DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);

    const int SM_XVIRTUALSCREEN = 76;
    const int SM_YVIRTUALSCREEN = 77;
    const int VK_LBUTTON = 0x01;

    // RAIL_WINDOW の「左 上 幅 高さ タイトル」
    static Dictionary<IntPtr, string> Snapshot()
    {
        var windows = new Dictionary<IntPtr, string>();
        var buf = new StringBuilder(512);
        EnumWindows(delegate (IntPtr hwnd, IntPtr lParam) {
            buf.Length = 0;
            GetClassName(hwnd, buf, buf.Capacity);
            if (buf.ToString() != "RAIL_WINDOW" || !IsWindowVisible(hwnd) || IsIconic(hwnd)) return true;
            RECT r;
            if (!GetWindowRect(hwnd, out r)) return true;
            buf.Length = 0;
            GetWindowText(hwnd, buf, buf.Capacity);
            string title = Convert.ToBase64String(Encoding.UTF8.GetBytes(buf.ToString()));
            windows[hwnd] = string.Format("{0} {1} {2} {3} {4}", r.Left, r.Top, r.Right - r.Left, r.Bottom - r.Top, title);
            return true;
        }, IntPtr.Zero);
        return windows;
    }

    public static void Run(int intervalMs, int recheckMs)
    {
        // スケールで換算しない、実際のピクセルの座標を使う
        SetThreadDpiAwarenessContext(new IntPtr(-4));

        // 読む側が終了すると標準入力が閉じるので、それを見て終了する
        // （.NET は標準出力のパイプが切れても書き込みを黙って捨てるので、書き込みでは気づけない）
        var stdinWatcher = new Thread(delegate () {
            try { while (Console.In.Read() >= 0) { } } catch { }
            Environment.Exit(0);
        });
        stdinWatcher.IsBackground = true;
        stdinWatcher.Start();

        var output = Console.Out;
        var previous = new Dictionary<IntPtr, string>();
        var sent = new Dictionary<IntPtr, string>();
        int lastRecheck = Environment.TickCount;
        while (true) {
            var current = Snapshot();
            foreach (var hwnd in new List<IntPtr>(sent.Keys)) {
                if (current.ContainsKey(hwnd)) continue;
                output.WriteLine("x {0}", hwnd.ToInt64());
                sent.Remove(hwnd);
            }
            // マウスのボタンを押している間（Weston の枠をドラッグして動かしている間など）は出力しない
            if ((GetAsyncKeyState(VK_LBUTTON) & 0x8000) == 0) {
                // 位置が合っているかを、窓が動いていなくてもときどき確かめ直してもらう
                bool recheck = unchecked(Environment.TickCount - lastRecheck) >= recheckMs;
                if (recheck) lastRecheck = Environment.TickCount;
                int vx = GetSystemMetrics(SM_XVIRTUALSCREEN);
                int vy = GetSystemMetrics(SM_YVIRTUALSCREEN);
                foreach (var w in current) {
                    string prev, last;
                    previous.TryGetValue(w.Key, out prev);
                    sent.TryGetValue(w.Key, out last);
                    // 動いている途中の位置は出さず、前回と同じ（止まった）ときだけ出す
                    if (w.Value != prev || (w.Value == last && !recheck)) continue;
                    output.WriteLine("w {0} {1} {2} {3}", w.Key.ToInt64(), vx, vy, w.Value);
                    sent[w.Key] = w.Value;
                }
            }
            output.Flush();
            previous = current;
            Thread.Sleep(intervalMs);
        }
    }
}
"@

[WslgWindows]::Run(100, 2000)
