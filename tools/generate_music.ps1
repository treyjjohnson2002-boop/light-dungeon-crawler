<#
.SYNOPSIS
    Synthesizes 4 seamless-looping Dungeon Defenders-inspired fantasy background
    music tracks (22.05kHz 16-bit PCM WAV) into assets/audio/music/:
      - bgm_tavern.wav  (Title, Main Menu, Home Cabin — warm medieval lute, flute & strings)
      - bgm_dungeon.wav (Dungeon Exploration & Combat — heroic driving strings, harp & war-drums)
      - bgm_boss.wav    (Boss Battles — intense orchestral brass, timpani & dark choir)
      - bgm_victory.wav (Victory Screen — triumphant golden tavern celebration fanfare)
#>
param(
    [string]$OutDir = "assets/audio/music"
)

$ErrorActionPreference = "Stop"

$musicCode = @"
using System;
using System.IO;

public static class FantasyMusicSynth
{
    private const int SR = 22050;

    private static double MidiToHz(int midi)
    {
        return 440.0 * Math.Pow(2.0, (midi - 69) / 12.0);
    }

    // Smooth circular-wrapped reverb so loops wrap seamlessly with ZERO click!
    private static void AddLoopReverb(double[] buf, double wet, double decay)
    {
        int n = buf.Length;
        int[] delays = { 821, 1361, 1999, 2803 };
        double[] acc = new double[n];
        for (int d = 0; d < delays.Length; d++)
        {
            int dl = delays[d];
            double g = decay * (1.0 - d * 0.08);
            double[] line = new double[n];
            // Two passes so reverb tail wraps smoothly around loop boundary!
            for (int pass = 0; pass < 2; pass++)
            {
                for (int i = 0; i < n; i++)
                {
                    int pi = (i - dl + n) % n;
                    line[i] = buf[i] + line[pi] * g;
                }
            }
            for (int i = 0; i < n; i++)
            {
                acc[i] += line[i] - buf[i];
            }
        }
        double inv = 1.0 / delays.Length;
        for (int i = 0; i < n; i++)
        {
            buf[i] = buf[i] * (1.0 - wet) + acc[i] * inv * wet;
        }
    }

    // Add a warm plucked lute / Celtic harp note with circular loop wrap
    private static void AddPluck(double[] buf, double startSec, double durSec, int midi, double amp)
    {
        int n = buf.Length;
        double f = MidiToHz(midi);
        int s0 = (int)(startSec * SR);
        int len = (int)(durSec * SR);
        for (int i = 0; i < len; i++)
        {
            double t = (double)i / SR;
            double attack = Math.Min(1.0, t / 0.008);
            double env = attack * Math.Exp(-t * 3.4);
            double v = (Math.Sin(2.0 * Math.PI * f * t) * 0.68
                      + Math.Sin(2.0 * Math.PI * f * 2.0 * t) * 0.24 * Math.Exp(-t * 4.5)
                      + Math.Sin(2.0 * Math.PI * f * 3.0 * t) * 0.10 * Math.Exp(-t * 7.0)) * env * amp;
            buf[(s0 + i) % n] += v;
        }
    }

    // Add warm medieval flute / woodwind melody note with gentle vibrato
    private static void AddFlute(double[] buf, double startSec, double durSec, int midi, double amp)
    {
        int n = buf.Length;
        double f = MidiToHz(midi);
        int s0 = (int)(startSec * SR);
        int len = (int)(durSec * SR);
        double ph = 0.0;
        for (int i = 0; i < len; i++)
        {
            double t = (double)i / SR;
            double u = (double)i / len;
            double env = Math.Min(1.0, t / 0.065) * Math.Min(1.0, (durSec - t) / 0.09);
            if (env < 0.0) env = 0.0;
            double vib = 1.0 + 0.005 * Math.Sin(2.0 * Math.PI * 5.2 * t) * Math.Min(1.0, t / 0.18);
            ph += 2.0 * Math.PI * f * vib / SR;
            double tone = Math.Sin(ph) * 0.78 + Math.Sin(ph * 2.0) * 0.16 + Math.Sin(ph * 3.0) * 0.05;
            buf[(s0 + i) % n] += tone * env * amp;
        }
    }

    // Add rich bowed string pad / cello note
    private static void AddStrings(double[] buf, double startSec, double durSec, int midi, double amp)
    {
        int n = buf.Length;
        double f = MidiToHz(midi);
        int s0 = (int)(startSec * SR);
        int len = (int)(durSec * SR);
        double ph1 = 0, ph2 = 0;
        for (int i = 0; i < len; i++)
        {
            double t = (double)i / SR;
            double env = Math.Min(1.0, t / 0.22) * Math.Min(1.0, (durSec - t) / 0.26);
            if (env < 0.0) env = 0.0;
            ph1 += 2.0 * Math.PI * f / SR;
            ph2 += 2.0 * Math.PI * (f * 1.003) / SR;
            double s1 = Math.Sin(ph1) * 0.52 + Math.Sin(ph1 * 2.0) * 0.24 + Math.Sin(ph1 * 3.0) * 0.12 + Math.Sin(ph1 * 4.0) * 0.06;
            double s2 = Math.Sin(ph2) * 0.48 + Math.Sin(ph2 * 2.0) * 0.20 + Math.Sin(ph2 * 3.0) * 0.09;
            buf[(s0 + i) % n] += (s1 + s2) * 0.5 * env * amp;
        }
    }

    // Add heroic fantasy brass / French horn note (classic Dungeon Defenders energy!)
    private static void AddBrass(double[] buf, double startSec, double durSec, int midi, double amp)
    {
        int n = buf.Length;
        double f = MidiToHz(midi);
        int s0 = (int)(startSec * SR);
        int len = (int)(durSec * SR);
        double ph = 0;
        for (int i = 0; i < len; i++)
        {
            double t = (double)i / SR;
            double att = Math.Min(1.0, t / 0.055);
            double rel = Math.Min(1.0, (durSec - t) / 0.12);
            double env = Math.Max(0.0, att * rel);
            double bright = 0.55 + 0.45 * Math.Min(1.0, t / 0.12);
            ph += 2.0 * Math.PI * f / SR;
            double w = Math.Sin(ph) * 0.58
                     + Math.Sin(ph * 2.0) * (0.34 * bright)
                     + Math.Sin(ph * 3.0) * (0.20 * bright)
                     + Math.Sin(ph * 4.0) * (0.11 * bright)
                     + Math.Sin(ph * 5.0) * (0.05 * bright);
            buf[(s0 + i) % n] += Math.Tanh(w * 1.1) * env * amp;
        }
    }

    // Add warm medieval bodhran / timpani drum hit
    private static void AddDrum(double[] buf, double startSec, double baseHz, double amp, Random rng, bool isAccent)
    {
        int n = buf.Length;
        int s0 = (int)(startSec * SR);
        int len = (int)((isAccent ? 0.34 : 0.22) * SR);
        double ph = 0;
        for (int i = 0; i < len; i++)
        {
            double t = (double)i / SR;
            double f = baseHz * (1.0 + 0.65 * Math.Exp(-t * 28.0));
            ph += 2.0 * Math.PI * f / SR;
            double body = Math.Sin(ph) * Math.Exp(-t * (isAccent ? 8.5 : 13.5));
            double skin = (rng.NextDouble() * 2.0 - 1.0) * Math.Exp(-t * 48.0) * 0.24;
            buf[(s0 + i) % n] += (body + skin) * amp;
        }
    }

    private static void NormalizeAndWrite(string path, double[] buf, double targetPeak)
    {
        double peak = 1e-6;
        for (int i = 0; i < buf.Length; i++)
        {
            double v = Math.Tanh(buf[i] * 1.05);
            buf[i] = v;
            double a = Math.Abs(v);
            if (a > peak) peak = a;
        }
        double gain = targetPeak / peak;

        Directory.CreateDirectory(Path.GetDirectoryName(path));
        using (var fs = new FileStream(path, FileMode.Create, FileAccess.Write))
        using (var bw = new BinaryWriter(fs))
        {
            int dataBytes = buf.Length * 2;
            bw.Write(new char[] { 'R', 'I', 'F', 'F' });
            bw.Write(36 + dataBytes);
            bw.Write(new char[] { 'W', 'A', 'V', 'E' });
            bw.Write(new char[] { 'f', 'm', 't', ' ' });
            bw.Write(16);
            bw.Write((short)1);
            bw.Write((short)1);
            bw.Write(SR);
            bw.Write(SR * 2);
            bw.Write((short)2);
            bw.Write((short)16);
            bw.Write(new char[] { 'd', 'a', 't', 'a' });
            bw.Write(dataBytes);
            for (int i = 0; i < buf.Length; i++)
            {
                double s = Math.Max(-1.0, Math.Min(1.0, buf[i] * gain));
                bw.Write((short)Math.Round(s * 32767.0));
            }
        }
    }

    public static void GenerateAll(string outDir)
    {
        var rng = new Random(9182);

        // ── 1. BGM_TAVERN.WAV: Cozy Dungeon Defenders Tavern & Home Cabin Theme (D Dorian, 96 BPM, 8 bars = 20.0s)
        {
            double beat = 60.0 / 96.0;
            int totalBeats = 32;
            double[] buf = new double[(int)Math.Round(totalBeats * beat * SR)];

            // 8-bar progression: Dm | C | Bb | A7 | Dm | F | C | Asus4-A
            int[][] chords = {
                new[] { 50, 57, 62, 65 }, // Dm
                new[] { 48, 55, 60, 64 }, // C
                new[] { 46, 53, 58, 62 }, // Bb
                new[] { 45, 52, 57, 61 }, // A
                new[] { 50, 57, 62, 65 }, // Dm
                new[] { 53, 57, 60, 65 }, // F
                new[] { 48, 55, 60, 64 }, // C
                new[] { 45, 52, 57, 62 }, // Asus4
            };
            for (int bar = 0; bar < 8; bar++)
            {
                double barT = bar * 4.0 * beat;
                int[] ch = chords[bar];
                // Warm sustained string pad + cello bass
                AddStrings(buf, barT, 4.1 * beat, ch[0] - 12, 0.22);
                AddStrings(buf, barT, 4.1 * beat, ch[1], 0.14);
                AddStrings(buf, barT, 4.1 * beat, ch[2], 0.12);
                // Rolling lute 8th-note tavern arpeggio
                int[] pat = { 0, 1, 2, 3, 2, 1, 3, 2 };
                for (int e = 0; e < 8; e++)
                {
                    AddPluck(buf, barT + e * 0.5 * beat, 1.4 * beat, ch[pat[e]], (e % 2 == 0) ? 0.26 : 0.18);
                }
                // Soft tavern frame drum
                AddDrum(buf, barT, 78.0, 0.22, rng, true);
                AddDrum(buf, barT + 2.0 * beat, 96.0, 0.14, rng, false);
                AddDrum(buf, barT + 3.0 * beat, 112.0, 0.11, rng, false);
            }

            // Memorable warm medieval flute melody across 8 bars
            int[,] mel = {
                { 0, 3, 74 }, { 3, 1, 76 }, { 4, 2, 77 }, { 6, 2, 76 },
                { 8, 3, 74 }, { 11, 1, 72 }, { 12, 4, 69 },
                { 16, 2, 74 }, { 18, 2, 77 }, { 20, 3, 81 }, { 23, 1, 79 },
                { 24, 2, 76 }, { 26, 2, 74 }, { 28, 4, 73 }
            };
            for (int m = 0; m < mel.GetLength(0); m++)
            {
                AddFlute(buf, mel[m, 0] * beat, mel[m, 1] * beat * 0.96, mel[m, 2], 0.26);
            }

            AddLoopReverb(buf, 0.28, 0.50);
            NormalizeAndWrite(Path.Combine(outDir, "bgm_tavern.wav"), buf, 0.80);
        }

        // ── 2. BGM_DUNGEON.WAV: Heroic Adventurous Dungeon Exploration & Combat (D Minor, 112 BPM, 8 bars = 17.14s)
        {
            double beat = 60.0 / 112.0;
            int totalBeats = 32;
            double[] buf = new double[(int)Math.Round(totalBeats * beat * SR)];

            int[][] chords = {
                new[] { 50, 57, 62, 65 }, // Dm
                new[] { 50, 57, 62, 65 }, // Dm
                new[] { 46, 53, 58, 62 }, // Bb
                new[] { 48, 55, 60, 64 }, // C
                new[] { 50, 57, 62, 65 }, // Dm
                new[] { 53, 57, 60, 65 }, // F
                new[] { 46, 53, 58, 62 }, // Bb
                new[] { 45, 52, 57, 61 }, // A
            };
            for (int bar = 0; bar < 8; bar++)
            {
                double barT = bar * 4.0 * beat;
                int[] ch = chords[bar];
                AddStrings(buf, barT, 4.05 * beat, ch[0] - 12, 0.24);
                AddStrings(buf, barT, 4.05 * beat, ch[2], 0.14);
                // Energetic driving dungeon harp ostinato
                int[] pat = { 0, 2, 1, 3, 0, 2, 3, 2 };
                for (int e = 0; e < 8; e++)
                {
                    AddPluck(buf, barT + e * 0.5 * beat, 0.9 * beat, ch[pat[e]], (e % 2 == 0) ? 0.26 : 0.18);
                }
                // Heroic dungeon percussion pulse
                AddDrum(buf, barT, 66.0, 0.34, rng, true);
                AddDrum(buf, barT + 1.5 * beat, 82.0, 0.22, rng, false);
                AddDrum(buf, barT + 2.0 * beat, 68.0, 0.30, rng, true);
                AddDrum(buf, barT + 3.0 * beat, 92.0, 0.20, rng, false);
                AddDrum(buf, barT + 3.5 * beat, 88.0, 0.18, rng, false);
            }

            // Bold heroic horn & flute dungeon adventure theme
            int[,] mel = {
                { 0, 2, 62 }, { 2, 1, 65 }, { 3, 1, 67 }, { 4, 3, 69 }, { 7, 1, 67 },
                { 8, 2, 65 }, { 10, 2, 62 }, { 12, 4, 67 },
                { 16, 2, 69 }, { 18, 1, 72 }, { 19, 1, 74 }, { 20, 3, 72 }, { 23, 1, 69 },
                { 24, 2, 70 }, { 26, 2, 69 }, { 28, 4, 64 }
            };
            for (int m = 0; m < mel.GetLength(0); m++)
            {
                AddBrass(buf, mel[m, 0] * beat, mel[m, 1] * beat * 0.94, mel[m, 2], 0.24);
                AddFlute(buf, mel[m, 0] * beat, mel[m, 1] * beat * 0.94, mel[m, 2] + 12, 0.12);
            }

            AddLoopReverb(buf, 0.26, 0.48);
            NormalizeAndWrite(Path.Combine(outDir, "bgm_dungeon.wav"), buf, 0.82);
        }

        // ── 3. BGM_BOSS.WAV: Epic Heroic Boss Battle Theme (E Minor / Phrygian, 132 BPM, 8 bars = 14.55s)
        {
            double beat = 60.0 / 132.0;
            int totalBeats = 32;
            double[] buf = new double[(int)Math.Round(totalBeats * beat * SR)];

            int[][] chords = {
                new[] { 40, 47, 52, 55 }, // Em
                new[] { 40, 47, 52, 55 }, // Em
                new[] { 41, 48, 53, 57 }, // F (Phrygian tension!)
                new[] { 38, 45, 50, 53 }, // Dm
                new[] { 40, 47, 52, 55 }, // Em
                new[] { 48, 55, 60, 64 }, // C
                new[] { 45, 52, 57, 60 }, // Am
                new[] { 47, 54, 59, 63 }, // B7
            };
            for (int bar = 0; bar < 8; bar++)
            {
                double barT = bar * 4.0 * beat;
                int[] ch = chords[bar];
                AddStrings(buf, barT, 4.05 * beat, ch[0], 0.28);
                AddStrings(buf, barT, 4.05 * beat, ch[2], 0.18);
                // Urgent driving 8th-note boss ostinato
                for (int e = 0; e < 8; e++)
                {
                    int note = (e % 4 == 0) ? ch[0] : ((e % 2 == 0) ? ch[1] : ch[2]);
                    AddPluck(buf, barT + e * 0.5 * beat, 0.55 * beat, note + 12, 0.22);
                    // Driving boss timpani
                    if (e == 0 || e == 3 || e == 4 || e == 6)
                    {
                        AddDrum(buf, barT + e * 0.5 * beat, (e == 0 || e == 4) ? 56.0 : 72.0, (e == 0 || e == 4) ? 0.44 : 0.28, rng, e == 0 || e == 4);
                    }
                }
            }

            // Dramatic soaring boss-fight brass melody
            int[,] mel = {
                { 0, 2, 64 }, { 2, 1, 67 }, { 3, 1, 71 }, { 4, 3, 72 }, { 7, 1, 71 },
                { 8, 2, 69 }, { 10, 2, 65 }, { 12, 4, 64 },
                { 16, 2, 64 }, { 18, 1, 71 }, { 19, 1, 74 }, { 20, 3, 76 }, { 23, 1, 74 },
                { 24, 2, 72 }, { 26, 2, 71 }, { 28, 4, 63 }
            };
            for (int m = 0; m < mel.GetLength(0); m++)
            {
                AddBrass(buf, mel[m, 0] * beat, mel[m, 1] * beat * 0.92, mel[m, 2], 0.32);
                AddBrass(buf, mel[m, 0] * beat, mel[m, 1] * beat * 0.92, mel[m, 2] - 12, 0.16);
            }

            AddLoopReverb(buf, 0.28, 0.50);
            NormalizeAndWrite(Path.Combine(outDir, "bgm_boss.wav"), buf, 0.84);
        }

        // ── 4. BGM_VICTORY.WAV: Triumphant Tavern Victory Celebration (G Major, 104 BPM, 8 bars = 18.46s)
        {
            double beat = 60.0 / 104.0;
            int totalBeats = 32;
            double[] buf = new double[(int)Math.Round(totalBeats * beat * SR)];

            int[][] chords = {
                new[] { 43, 50, 55, 59 }, // G
                new[] { 48, 55, 60, 64 }, // C
                new[] { 50, 57, 62, 66 }, // D
                new[] { 43, 50, 55, 59 }, // G
                new[] { 40, 47, 52, 55 }, // Em
                new[] { 48, 55, 60, 64 }, // C
                new[] { 50, 57, 62, 66 }, // D
                new[] { 50, 57, 62, 66 }, // D
            };
            for (int bar = 0; bar < 8; bar++)
            {
                double barT = bar * 4.0 * beat;
                int[] ch = chords[bar];
                AddStrings(buf, barT, 4.1 * beat, ch[0], 0.22);
                AddStrings(buf, barT, 4.1 * beat, ch[2], 0.14);
                int[] pat = { 0, 1, 2, 3, 2, 3, 1, 2 };
                for (int e = 0; e < 8; e++)
                {
                    AddPluck(buf, barT + e * 0.5 * beat, 1.3 * beat, ch[pat[e]] + 12, 0.24);
                }
                AddDrum(buf, barT, 74.0, 0.26, rng, true);
                AddDrum(buf, barT + 2.0 * beat, 92.0, 0.18, rng, false);
                AddDrum(buf, barT + 3.0 * beat, 108.0, 0.14, rng, false);
            }

            int[,] mel = {
                { 0, 2, 67 }, { 2, 1, 71 }, { 3, 1, 74 }, { 4, 3, 76 }, { 7, 1, 74 },
                { 8, 2, 78 }, { 10, 2, 74 }, { 12, 4, 71 },
                { 16, 2, 76 }, { 18, 2, 79 }, { 20, 3, 76 }, { 23, 1, 74 },
                { 24, 2, 74 }, { 26, 2, 71 }, { 28, 4, 74 }
            };
            for (int m = 0; m < mel.GetLength(0); m++)
            {
                AddBrass(buf, mel[m, 0] * beat, mel[m, 1] * beat * 0.94, mel[m, 2], 0.22);
                AddFlute(buf, mel[m, 0] * beat, mel[m, 1] * beat * 0.94, mel[m, 2] + 12, 0.18);
            }

            AddLoopReverb(buf, 0.30, 0.52);
            NormalizeAndWrite(Path.Combine(outDir, "bgm_victory.wav"), buf, 0.80);
        }
    }
}
"@

Add-Type -TypeDefinition $musicCode
Write-Host "Synthesizing 4 seamless fantasy background music tracks into $OutDir ..."
[FantasyMusicSynth]::GenerateAll((Join-Path (Get-Location).Path $OutDir))
Write-Host "Done!"
