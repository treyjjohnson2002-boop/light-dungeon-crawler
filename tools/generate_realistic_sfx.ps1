<#
.SYNOPSIS
    High-fidelity 44.1kHz 16-bit Dungeon Defenders-inspired physical & fantasy DSP
    synthesizer for all Tiny Dungeon SFX (heroic steel swings, punchy arcade-fantasy
    hits, Apprentice crystalline magic, Huntress bows, Fireball/Lightning/Frost towers,
    deep non-dribbling poison & windups, mana-gem chimes, tavern UI taps, chest fanfare,
    level-up brass/choir arpeggios, and wave-complete victory horns).
#>
param(
    [string]$OutDir = "assets/audio/sfx"
)

$ErrorActionPreference = "Stop"

$dspCode = @"
using System;
using System.IO;

public static class RealisticSfxSynth
{
    private const int SR = 44100;

    private struct Biquad
    {
        public double b0, b1, b2, a1, a2;
        public double z1, z2;

        public void SetLowPass(double freq, double q)
        {
            freq = Math.Max(20.0, Math.Min(SR * 0.45, freq));
            double w0 = 2.0 * Math.PI * freq / SR;
            double cosw = Math.Cos(w0);
            double alpha = Math.Sin(w0) / (2.0 * Math.Max(0.1, q));
            double a0 = 1.0 + alpha;
            b0 = ((1.0 - cosw) * 0.5) / a0;
            b1 = (1.0 - cosw) / a0;
            b2 = b0;
            a1 = (-2.0 * cosw) / a0;
            a2 = (1.0 - alpha) / a0;
        }

        public void SetHighPass(double freq, double q)
        {
            freq = Math.Max(20.0, Math.Min(SR * 0.45, freq));
            double w0 = 2.0 * Math.PI * freq / SR;
            double cosw = Math.Cos(w0);
            double alpha = Math.Sin(w0) / (2.0 * Math.Max(0.1, q));
            double a0 = 1.0 + alpha;
            b0 = ((1.0 + cosw) * 0.5) / a0;
            b1 = -(1.0 + cosw) / a0;
            b2 = b0;
            a1 = (-2.0 * cosw) / a0;
            a2 = (1.0 - alpha) / a0;
        }

        public void SetBandPass(double freq, double q)
        {
            freq = Math.Max(20.0, Math.Min(SR * 0.45, freq));
            double w0 = 2.0 * Math.PI * freq / SR;
            double cosw = Math.Cos(w0);
            double alpha = Math.Sin(w0) / (2.0 * Math.Max(0.1, q));
            double a0 = 1.0 + alpha;
            b0 = alpha / a0;
            b1 = 0.0;
            b2 = -alpha / a0;
            a1 = (-2.0 * cosw) / a0;
            a2 = (1.0 - alpha) / a0;
        }

        public double Process(double x)
        {
            double y = b0 * x + z1;
            z1 = b1 * x - a1 * y + z2;
            z2 = b2 * x - a2 * y;
            return y;
        }
    }

    private static double NextNoise(Random rng)
    {
        return rng.NextDouble() * 2.0 - 1.0;
    }

    private static void AddRoomReverb(double[] buf, double wet, double decay)
    {
        int[] delays = { 739, 1181, 1699, 2411, 3191 };
        double[] acc = new double[buf.Length];
        for (int d = 0; d < delays.Length; d++)
        {
            int dl = delays[d];
            double g = decay * (1.0 - d * 0.08);
            double[] line = new double[buf.Length];
            for (int i = 0; i < buf.Length; i++)
            {
                double prev = (i >= dl) ? line[i - dl] : 0.0;
                line[i] = buf[i] + prev * g;
                acc[i] += line[i] - buf[i];
            }
        }
        double inv = 1.0 / delays.Length;
        for (int i = 0; i < buf.Length; i++)
        {
            buf[i] = buf[i] * (1.0 - wet) + acc[i] * inv * wet;
        }
    }

    // Warm harmonic brass / fantasy horn oscillator helper (classic DD fanfare timbre)
    private static double BrassWave(double phase, double brightness)
    {
        return Math.Sin(phase) * 0.62
             + Math.Sin(phase * 2.0) * (0.34 * brightness)
             + Math.Sin(phase * 3.0) * (0.20 * brightness)
             + Math.Sin(phase * 4.0) * (0.11 * brightness)
             + Math.Sin(phase * 5.0) * (0.05 * brightness);
    }

    // Sparkling Eternia crystal bell/chime helper (classic DD mana/magic chime timbre)
    private static double CrystalBell(double t, double freq, double decay)
    {
        if (t < 0.0) return 0.0;
        double e1 = Math.Exp(-t * decay);
        double e2 = Math.Exp(-t * decay * 1.9);
        double e3 = Math.Exp(-t * decay * 3.2);
        return Math.Sin(2.0 * Math.PI * freq * t) * e1 * 0.62
             + Math.Sin(2.0 * Math.PI * freq * 2.002 * t) * e2 * 0.28
             + Math.Sin(2.0 * Math.PI * freq * 3.01 * t) * e3 * 0.14;
    }

    private static void NormalizeAndWrite(string path, double[] buf, double targetPeak)
    {
        int fadeIn = Math.Min(160, buf.Length / 10);
        int fadeOut = Math.Min(820, buf.Length / 4);
        double peak = 1e-6;
        for (int i = 0; i < buf.Length; i++)
        {
            double v = Math.Tanh(buf[i] * 1.18);
            if (i < fadeIn) v *= (double)i / fadeIn;
            if (i > buf.Length - fadeOut) v *= (double)(buf.Length - i) / fadeOut;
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
        var rng = new Random(2027);

        // 1. SWING SWORD (DD Squire style): snappy heroic air swoosh + bright tempered steel "shing"
        {
            int n = (int)(SR * 0.27);
            double[] buf = new double[n];
            Biquad bpAir = new Biquad();
            Biquad bpSnap = new Biquad();
            double ph1 = 0, ph2 = 0, ph3 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Sin(Math.Pow(u, 0.68) * Math.PI);
                bpAir.SetBandPass(520.0 + Math.Sin(u * Math.PI) * 1650.0, 2.1);
                bpSnap.SetBandPass(2200.0 + (1.0 - u) * 1800.0, 3.0);
                double nz = NextNoise(rng);
                double air = bpAir.Process(nz) * 1.45 + bpSnap.Process(nz) * 0.72;
                ph1 += 2.0 * Math.PI * (1280.0 + u * 260.0) / SR;
                ph2 += 2.0 * Math.PI * (2560.0 - u * 180.0) / SR;
                ph3 += 2.0 * Math.PI * (1920.0 + u * 120.0) / SR;
                double shing = (Math.Sin(ph1) * 0.22 + Math.Sin(ph2) * 0.14 + Math.Sin(ph3) * 0.10) * Math.Exp(-t * 13.0);
                buf[i] = (air + shing) * env;
            }
            AddRoomReverb(buf, 0.14, 0.36);
            NormalizeAndWrite(Path.Combine(outDir, "swing_sword.wav"), buf, 0.90);
        }

        // 2. SWING HEAVY (DD Squire/Barbarian Heavy Cleave): punchy wind cleave + deep metallic hum
        {
            int n = (int)(SR * 0.40);
            double[] buf = new double[n];
            Biquad bpLow = new Biquad();
            Biquad bpMid = new Biquad();
            double ph = 0, phSteel = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Pow(Math.Sin(Math.Pow(u, 0.76) * Math.PI), 1.05);
                bpLow.SetBandPass(160.0 + Math.Sin(u * Math.PI) * 580.0, 1.6);
                bpMid.SetBandPass(880.0 + Math.Sin(u * Math.PI) * 1120.0, 2.3);
                double nz = NextNoise(rng);
                ph += 2.0 * Math.PI * (115.0 - u * 44.0) / SR;
                phSteel += 2.0 * Math.PI * (760.0 + u * 140.0) / SR;
                double sub = Math.Sin(ph) * 0.48 * Math.Exp(-t * 5.2);
                double steel = Math.Sin(phSteel) * 0.18 * Math.Exp(-t * 10.0);
                buf[i] = (bpLow.Process(nz) * 1.85 + bpMid.Process(nz) * 0.95 + sub + steel) * env;
            }
            AddRoomReverb(buf, 0.18, 0.42);
            NormalizeAndWrite(Path.Combine(outDir, "swing_heavy.wav"), buf, 0.92);
        }

        // 3. SWING DAGGER (DD Monk/Rogue flurry): razor-crisp rapid air whip + light steel glint
        {
            int n = (int)(SR * 0.16);
            double[] buf = new double[n];
            Biquad bp = new Biquad();
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double u = (double)i / n;
                double env = Math.Sin(Math.Pow(u, 0.58) * Math.PI);
                bp.SetBandPass(1650.0 + (1.0 - u) * 2800.0, 2.4);
                ph += 2.0 * Math.PI * (2400.0 - u * 600.0) / SR;
                buf[i] = (bp.Process(NextNoise(rng)) * 1.45 + Math.Sin(ph) * 0.18 * Math.Exp(-u * 6.0)) * env;
            }
            NormalizeAndWrite(Path.Combine(outDir, "swing_dagger.wav"), buf, 0.88);
        }

        // 4. BOW DRAW (DD Huntress style): tight elastic string pull + subtle warm wood flex
        {
            int n = (int)(SR * 0.38);
            double[] buf = new double[n];
            Biquad bpWood = new Biquad();
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Sin(u * Math.PI) * (0.5 + 0.5 * u);
                double pulse = Math.Pow(0.5 + 0.5 * Math.Sin(2.0 * Math.PI * (18.0 + u * 26.0) * t), 4.0);
                bpWood.SetBandPass(360.0 + u * 280.0, 3.5);
                ph += 2.0 * Math.PI * (150.0 + u * 85.0) / SR;
                buf[i] = (bpWood.Process(NextNoise(rng) * pulse * 2.0 + Math.Sin(ph) * 0.30)) * env;
            }
            NormalizeAndWrite(Path.Combine(outDir, "bow_draw.wav"), buf, 0.76);
        }

        // 5. BOW RELEASE: deep weighty wooden longbow string thwum + low-mid airy fletch whoosh (non-shrill)
        {
            int n = (int)(SR * 0.30);
            double[] buf = new double[n];
            Biquad bpZip = new Biquad();
            Biquad lpWood = new Biquad();
            lpWood.SetLowPass(320.0, 1.0);
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double f0 = 96.0 + 38.0 * Math.Exp(-t * 24.0);
                ph1 += 2.0 * Math.PI * f0 / SR;
                ph2 += 2.0 * Math.PI * (f0 * 2.0) / SR;
                double twang = (Math.Sin(ph1) * 0.92 + Math.Sin(ph2) * 0.24) * Math.Exp(-t * 14.5);
                bpZip.SetBandPass(880.0 * Math.Exp(-t * 5.5) + 320.0, 1.4);
                double nz = NextNoise(rng);
                double zip = bpZip.Process(nz) * Math.Exp(-t * 12.5) * 1.15;
                double wood = lpWood.Process(nz) * Math.Exp(-t * 24.0) * 1.35;
                buf[i] = twang + zip + wood;
            }
            AddRoomReverb(buf, 0.12, 0.30);
            NormalizeAndWrite(Path.Combine(outDir, "bow_release.wav"), buf, 0.90);
        }

        // 6. HIT MELEE (DD Heroic Arcade-Fantasy Impact): punchy meaty thwack + heroic steel bite
        {
            int n = (int)(SR * 0.24);
            double[] buf = new double[n];
            Biquad lpBody = new Biquad();
            lpBody.SetLowPass(460.0, 0.9);
            Biquad bpBite = new Biquad();
            bpBite.SetBandPass(1650.0, 1.8);
            double ph = 0, phClang = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                ph += 2.0 * Math.PI * (165.0 * Math.Exp(-t * 24.0) + 58.0) / SR;
                phClang += 2.0 * Math.PI * 1120.0 / SR;
                double thud = Math.Sin(ph) * Math.Exp(-t * 18.0) * 1.05;
                double nz = NextNoise(rng);
                double punch = lpBody.Process(nz) * Math.Exp(-t * 22.0) * 1.55;
                double bite = bpBite.Process(nz) * Math.Exp(-t * 42.0) * 1.25 + Math.Sin(phClang) * Math.Exp(-t * 28.0) * 0.22;
                buf[i] = thud + punch + bite;
            }
            AddRoomReverb(buf, 0.12, 0.32);
            NormalizeAndWrite(Path.Combine(outDir, "hit_melee.wav"), buf, 0.94);
        }

        // 7. HIT HEAVY (DD Squire Heavy Slam / Crit): massive punchy armor crunch + heroic anvil clang
        {
            int n = (int)(SR * 0.42);
            double[] buf = new double[n];
            Biquad lpCrunch = new Biquad();
            lpCrunch.SetLowPass(620.0, 1.0);
            double ph = 0, m1 = 0, m2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                ph += 2.0 * Math.PI * (138.0 * Math.Exp(-t * 16.0) + 42.0) / SR;
                m1 += 2.0 * Math.PI * 740.0 / SR;
                m2 += 2.0 * Math.PI * 1108.0 / SR;
                double boom = Math.Sin(ph) * Math.Exp(-t * 10.0) * 1.15;
                double crunch = lpCrunch.Process(NextNoise(rng)) * Math.Exp(-t * 15.0) * 1.75;
                double clang = (Math.Sin(m1) * 0.32 + Math.Sin(m2) * 0.20) * Math.Exp(-t * 11.5);
                buf[i] = boom + crunch + clang;
            }
            AddRoomReverb(buf, 0.20, 0.44);
            NormalizeAndWrite(Path.Combine(outDir, "hit_heavy.wav"), buf, 0.95);
        }

        // 8. HIT ARROW (DD Huntress Bolt Impact): crisp wooden thunk + snappy impact pop
        {
            int n = (int)(SR * 0.18);
            double[] buf = new double[n];
            Biquad bpWood = new Biquad();
            bpWood.SetBandPass(860.0, 2.8);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                ph += 2.0 * Math.PI * (220.0 * Math.Exp(-t * 34.0) + 74.0) / SR;
                double thwack = Math.Sin(ph) * Math.Exp(-t * 28.0) * 0.92;
                double shaft = bpWood.Process(NextNoise(rng)) * Math.Exp(-t * 34.0) * 1.35;
                buf[i] = thwack + shaft;
            }
            NormalizeAndWrite(Path.Combine(outDir, "hit_arrow.wav"), buf, 0.90);
        }

        // 9. HIT WALL: solid dungeon masonry thud + stone chip
        {
            int n = (int)(SR * 0.26);
            double[] buf = new double[n];
            Biquad lpStone = new Biquad();
            lpStone.SetLowPass(340.0, 0.9);
            Biquad bpChip = new Biquad();
            bpChip.SetBandPass(1050.0, 1.4);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                ph += 2.0 * Math.PI * (98.0 * Math.Exp(-t * 26.0) + 44.0) / SR;
                double nz = NextNoise(rng);
                buf[i] = Math.Sin(ph) * Math.Exp(-t * 22.0) * 0.85
                       + lpStone.Process(nz) * Math.Exp(-t * 20.0) * 1.4
                       + bpChip.Process(nz) * Math.Exp(-t * 34.0) * 0.65;
            }
            AddRoomReverb(buf, 0.20, 0.42);
            NormalizeAndWrite(Path.Combine(outDir, "hit_wall.wav"), buf, 0.88);
        }

        // 9b. SPELL HIT WALL: resonant magical stone fizzle-thump + crystal scatter
        {
            int n = (int)(SR * 0.56);
            double[] buf = new double[n];
            Biquad lpBoom = new Biquad();
            lpBoom.SetLowPass(260.0, 0.9);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                ph += 2.0 * Math.PI * (88.0 * Math.Exp(-t * 9.0) + 40.0) / SR;
                double nz = NextNoise(rng);
                double boom = Math.Sin(ph) * Math.Exp(-t * 6.5) * 1.1 + lpBoom.Process(nz) * Math.Exp(-t * 7.0) * 1.7;
                double shimmer = CrystalBell(t, 659.25, 11.0) * 0.26 + CrystalBell(t - 0.03, 987.77, 14.0) * 0.18;
                buf[i] = boom + shimmer;
            }
            AddRoomReverb(buf, 0.30, 0.52);
            NormalizeAndWrite(Path.Combine(outDir, "spell_hit_wall.wav"), buf, 0.90);
        }

        // 10. CAST FIRE (DD Fireball Tower): warm heroic flame fwoom + lively ember crackle
        {
            int n = (int)(SR * 0.58);
            double[] buf = new double[n];
            Biquad lpFlame = new Biquad();
            Biquad lpSub = new Biquad();
            lpSub.SetLowPass(170.0, 0.85);
            Biquad bpCrack = new Biquad();
            bpCrack.SetBandPass(1100.0, 1.4);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Pow(Math.Min(1.0, t / 0.06), 0.7) * Math.Exp(-t * 3.8);
                lpFlame.SetLowPass(240.0 + Math.Sin(u * Math.PI) * 520.0, 0.9);
                double nz = NextNoise(rng);
                ph += 2.0 * Math.PI * (78.0 + Math.Sin(u * Math.PI) * 36.0) / SR;
                double roar = lpFlame.Process(nz) * 1.85 + lpSub.Process(nz) * 1.9 + Math.Sin(ph) * 0.42;
                double pop = (rng.NextDouble() > 0.992) ? NextNoise(rng) * 2.5 : 0.0;
                buf[i] = roar * env + bpCrack.Process(pop) * 0.55 * Math.Exp(-t * 2.8);
            }
            AddRoomReverb(buf, 0.22, 0.44);
            NormalizeAndWrite(Path.Combine(outDir, "cast_fire.wav"), buf, 0.92);
        }

        // 11. HIT FIRE (DD Fireball Impact): big warm arcade fireball boom + crackling flare
        {
            int n = (int)(SR * 0.66);
            double[] buf = new double[n];
            Biquad lpBoom = new Biquad();
            lpBoom.SetLowPass(240.0, 0.85);
            Biquad bpWarm = new Biquad();
            bpWarm.SetBandPass(480.0, 0.95);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                ph += 2.0 * Math.PI * (92.0 * Math.Exp(-t * 8.5) + 34.0) / SR;
                double sub = Math.Sin(ph) * Math.Exp(-t * 6.0) * 1.25;
                double nz = NextNoise(rng);
                double blast = lpBoom.Process(nz) * Math.Exp(-t * 5.2) * 2.3;
                double warm = bpWarm.Process(nz) * Math.Exp(-t * 4.0) * 1.15;
                buf[i] = sub + blast + warm;
            }
            AddRoomReverb(buf, 0.26, 0.48);
            NormalizeAndWrite(Path.Combine(outDir, "hit_fire.wav"), buf, 0.94);
        }

        // 12. CAST FROST (DD Frostbite Tower): sparkling crystalline glockenspiel shimmer + chill whoosh
        {
            int n = (int)(SR * 0.56);
            double[] buf = new double[n];
            Biquad bpWind = new Biquad();
            double[] notes = { 1046.5, 1318.5, 1567.98, 2093.0 };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                bpWind.SetBandPass(900.0 + Math.Sin(u * Math.PI) * 1500.0, 1.8);
                double wind = bpWind.Process(NextNoise(rng)) * Math.Sin(u * Math.PI) * 0.65;
                double ice = 0.0;
                for (int k = 0; k < notes.Length; k++)
                {
                    ice += CrystalBell(t - k * 0.032, notes[k], 8.5 + k * 1.2) * 0.34;
                }
                buf[i] = wind + ice;
            }
            AddRoomReverb(buf, 0.28, 0.52);
            NormalizeAndWrite(Path.Combine(outDir, "cast_frost.wav"), buf, 0.88);
        }

        // 13. HIT FROST (DD Ice Shatter): crisp frozen crystal chime burst + solid chill thud
        {
            int n = (int)(SR * 0.50);
            double[] buf = new double[n];
            Biquad bpIce = new Biquad();
            bpIce.SetBandPass(1800.0, 1.2);
            double[] shards = { 1174.66, 1567.98, 1975.53, 2349.32, 3135.96 };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double crunch = bpIce.Process(NextNoise(rng)) * Math.Exp(-t * 24.0) * 1.15;
                double ring = 0.0;
                for (int k = 0; k < shards.Length; k++)
                {
                    ring += CrystalBell(t - (k % 3) * 0.018, shards[k], 12.0 + k * 1.8) * 0.26;
                }
                double thump = Math.Sin(2.0 * Math.PI * 115.0 * t) * Math.Exp(-t * 22.0) * 0.52;
                buf[i] = crunch + ring + thump;
            }
            AddRoomReverb(buf, 0.24, 0.48);
            NormalizeAndWrite(Path.Combine(outDir, "hit_frost.wav"), buf, 0.90);
        }

        // 14. CAST LIGHTNING (DD Lightning Tower): energetic Tesla-arc zap + resonant electric pulse
        {
            int n = (int)(SR * 0.46);
            double[] buf = new double[n];
            Biquad bpZap = new Biquad();
            bpZap.SetBandPass(1950.0, 1.2);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env = Math.Exp(-t * 6.8);
                double pulse = (Math.Sin(t * 88.0) > 0.1) ? 1.0 : 0.35;
                double nz = NextNoise(rng);
                double zap = bpZap.Process(nz) * pulse * Math.Exp(-t * 9.5) * 1.35;
                ph += 2.0 * Math.PI * (145.0 + 48.0 * Math.Sin(t * 140.0)) / SR;
                double hum = Math.Tanh(Math.Sin(ph) * 2.4) * 0.42 * env;
                buf[i] = zap + hum + CrystalBell(t, 1318.5, 16.0) * 0.18;
            }
            AddRoomReverb(buf, 0.20, 0.44);
            NormalizeAndWrite(Path.Combine(outDir, "cast_lightning.wav"), buf, 0.90);
        }

        // 15. HIT LIGHTNING (DD Storm Strike): punchy thunder crack + rolling storm boom
        {
            int n = (int)(SR * 0.62);
            double[] buf = new double[n];
            Biquad lpThunder = new Biquad();
            lpThunder.SetLowPass(260.0, 0.85);
            Biquad bpCrack = new Biquad();
            bpCrack.SetBandPass(2100.0, 1.1);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double nz = NextNoise(rng);
                double crack = bpCrack.Process(nz) * (Math.Exp(-t * 28.0) + 0.42 * Math.Exp(-Math.Pow((t - 0.045) * 36.0, 2.0))) * 1.5;
                double thunder = lpThunder.Process(nz) * Math.Exp(-t * 4.4) * 2.2;
                ph += 2.0 * Math.PI * (86.0 * Math.Exp(-t * 6.5) + 38.0) / SR;
                double sub = Math.Sin(ph) * Math.Exp(-t * 7.5) * 0.98;
                buf[i] = crack + thunder + sub;
            }
            AddRoomReverb(buf, 0.28, 0.54);
            NormalizeAndWrite(Path.Combine(outDir, "hit_lightning.wav"), buf, 0.94);
        }

        // 16. CAST POISON: deep venomous miasma whoosh + dark corrosive low pulse (no high-pitched bubbling/dribbling)
        {
            int n = (int)(SR * 0.44);
            double[] buf = new double[n];
            Biquad bpMiasma = new Biquad();
            Biquad lpBody = new Biquad();
            lpBody.SetLowPass(250.0, 1.05);
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Pow(Math.Min(1.0, t / 0.045), 0.75) * Math.Exp(-t * 4.5);
                bpMiasma.SetBandPass(700.0 - u * 310.0, 1.15);
                ph1 += 2.0 * Math.PI * (108.0 - u * 32.0) / SR;
                ph2 += 2.0 * Math.PI * (162.0 - u * 44.0) / SR;
                double nz = NextNoise(rng);
                double whoosh = bpMiasma.Process(nz) * 1.10;
                double body = lpBody.Process(nz) * 1.25 + (Math.Sin(ph1) * 0.54 + Math.Sin(ph2) * 0.24);
                buf[i] = Math.Tanh((whoosh + body) * 1.12) * env;
            }
            AddRoomReverb(buf, 0.18, 0.40);
            NormalizeAndWrite(Path.Combine(outDir, "cast_poison.wav"), buf, 0.86);
        }

        // 17. HIT POISON: weighty caustic thud + dark low-mid corrosive sear (no shrill sizzle)
        {
            int n = (int)(SR * 0.42);
            double[] buf = new double[n];
            Biquad bpSear = new Biquad();
            bpSear.SetBandPass(820.0, 1.1);
            Biquad lpThud = new Biquad();
            lpThud.SetLowPass(230.0, 1.0);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double nz = NextNoise(rng);
                ph += 2.0 * Math.PI * (124.0 * Math.Exp(-t * 9.0) + 52.0) / SR;
                double impact = (Math.Sin(ph) * 0.88 + lpThud.Process(nz) * 1.35) * Math.Exp(-t * 11.5);
                double sear = bpSear.Process(nz) * Math.Exp(-t * 5.8) * 0.86;
                buf[i] = Math.Tanh((impact + sear) * 1.18);
            }
            AddRoomReverb(buf, 0.18, 0.36);
            NormalizeAndWrite(Path.Combine(outDir, "hit_poison.wav"), buf, 0.88);
        }

        // 18. CAST ARCANE (Iconic DD Apprentice Staff): sparkling crystalline magic-missile shimmer + airy pulse
        {
            int n = (int)(SR * 0.52);
            double[] buf = new double[n];
            Biquad bpAir = new Biquad();
            double[] notes = { 523.25, 659.25, 783.99, 1046.50, 1318.51 };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double chime = 0.0;
                for (int k = 0; k < notes.Length; k++)
                {
                    chime += CrystalBell(t - k * 0.022, notes[k], 7.2 + k * 0.8) * (0.36 / (1.0 + k * 0.18));
                }
                bpAir.SetBandPass(800.0 + u * 1800.0, 2.0);
                double air = bpAir.Process(NextNoise(rng)) * Math.Sin(u * Math.PI) * 0.48;
                double pulse = Math.Sin(2.0 * Math.PI * (261.63 + u * 120.0) * t) * Math.Exp(-t * 7.0) * 0.30;
                buf[i] = chime + air + pulse;
            }
            AddRoomReverb(buf, 0.28, 0.52);
            NormalizeAndWrite(Path.Combine(outDir, "cast_arcane.wav"), buf, 0.88);
        }

        // 19. CAST ENEMY (DD Dark Elf Mage / Goblin Shaman): punchy dark-mana orb launch
        {
            int n = (int)(SR * 0.56);
            double[] buf = new double[n];
            Biquad lp = new Biquad();
            lp.SetLowPass(380.0, 1.1);
            Biquad bpDark = new Biquad();
            bpDark.SetBandPass(640.0, 2.6);
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env = Math.Pow(Math.Min(1.0, t / 0.045), 0.7) * Math.Exp(-t * 3.8);
                ph1 += 2.0 * Math.PI * (92.0 * Math.Exp(-t * 3.5) + 48.0) / SR;
                ph2 += 2.0 * Math.PI * (148.0 - t * 34.0) / SR;
                double nz = NextNoise(rng);
                double dark = Math.Sin(ph1) * 0.90 + Math.Sin(ph2) * 0.38;
                double surge = lp.Process(nz) * 1.15 + bpDark.Process(nz) * 0.62;
                buf[i] = (dark + surge) * env;
            }
            AddRoomReverb(buf, 0.30, 0.54);
            NormalizeAndWrite(Path.Combine(outDir, "cast_enemy.wav"), buf, 0.90);
        }

        // 19b. ENEMY WINDUP MELEE: deep heavy blade draw + low orcish snarl (non-shrill)
        {
            int n = (int)(SR * 0.42);
            double[] buf = new double[n];
            Biquad bpDraw = new Biquad();
            Biquad lpGrowl = new Biquad();
            lpGrowl.SetLowPass(230.0, 1.2);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double u = (double)i / n;
                double env = Math.Pow(u, 0.85) * (1.0 - Math.Pow(Math.Max(0.0, (u - 0.88) / 0.12), 2.0));
                bpDraw.SetBandPass(380.0 + u * 290.0, 1.5);
                ph += 2.0 * Math.PI * (66.0 + u * 24.0) / SR;
                double nz = NextNoise(rng);
                buf[i] = (bpDraw.Process(nz) * 0.82 + lpGrowl.Process(Math.Tanh(Math.Sin(ph) * 2.0) + nz * 0.50) * 1.05) * env;
            }
            AddRoomReverb(buf, 0.16, 0.36);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_windup_melee.wav"), buf, 0.82);
        }

        // 19c. ENEMY WINDUP HEAVY (DD Ogre Swing Prep): deep subterranean groan + sub-bass swell
        {
            int n = (int)(SR * 0.64);
            double[] buf = new double[n];
            Biquad lp = new Biquad();
            lp.SetLowPass(200.0, 1.1);
            Biquad bpGroan = new Biquad();
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double u = (double)i / n;
                double env = Math.Pow(u, 0.9) * (1.0 - Math.Pow(Math.Max(0.0, (u - 0.90) / 0.10), 2.0));
                bpGroan.SetBandPass(115.0 + u * 105.0, 2.1);
                ph1 += 2.0 * Math.PI * (42.0 + u * 18.0) / SR;
                ph2 += 2.0 * Math.PI * (63.0 + u * 26.0) / SR;
                double nz = NextNoise(rng);
                double groan = Math.Tanh((Math.Sin(ph1) * 0.82 + Math.Sin(ph2) * 0.42) * 1.5) * 0.78 + bpGroan.Process(nz) * 0.98;
                buf[i] = (groan + lp.Process(nz) * 1.32) * env;
            }
            AddRoomReverb(buf, 0.26, 0.48);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_windup_heavy.wav"), buf, 0.86);
        }

        // 19d. ENEMY WINDUP SPELL: low dark ritual hum + shadow rush (non-shrill)
        {
            int n = (int)(SR * 0.56);
            double[] buf = new double[n];
            Biquad bpShadow = new Biquad();
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Pow(u, 1.05) * (1.0 - Math.Pow(Math.Max(0.0, (u - 0.88) / 0.12), 2.0));
                ph1 += 2.0 * Math.PI * (70.0 + u * 22.0) / SR;
                ph2 += 2.0 * Math.PI * (105.0 + u * 32.0) / SR;
                double drone = (Math.Sin(ph1) * 0.72 + Math.Sin(ph2) * 0.36) * (0.78 + 0.22 * Math.Sin(t * 14.0));
                bpShadow.SetBandPass(250.0 + u * 260.0, 1.8);
                buf[i] = (drone + bpShadow.Process(NextNoise(rng)) * 0.72) * env;
            }
            AddRoomReverb(buf, 0.28, 0.50);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_windup_spell.wav"), buf, 0.84);
        }

        // 20. BOSS SLAM (DD Ogre / Boss Ground Smash): huge seismic shockwave + stone scatter
        {
            int n = (int)(SR * 0.82);
            double[] buf = new double[n];
            Biquad lpQuake = new Biquad();
            lpQuake.SetLowPass(195.0, 0.9);
            Biquad bpRock = new Biquad();
            bpRock.SetBandPass(720.0, 1.2);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                ph += 2.0 * Math.PI * (92.0 * Math.Exp(-t * 7.2) + 30.0) / SR;
                double nz = NextNoise(rng);
                buf[i] = Math.Sin(ph) * Math.Exp(-t * 4.4) * 1.28
                       + lpQuake.Process(nz) * Math.Exp(-t * 4.0) * 2.35
                       + bpRock.Process(nz) * Math.Exp(-t * 6.8) * 1.05;
            }
            AddRoomReverb(buf, 0.32, 0.58);
            NormalizeAndWrite(Path.Combine(outDir, "boss_slam.wav"), buf, 0.96);
        }

        // 21. BOSS ROAR (DD Boss Wave Horn + Monster Bellow): deep war-horn brass over guttural roar
        {
            int n = (int)(SR * 1.12);
            double[] buf = new double[n];
            Biquad f1 = new Biquad();
            Biquad f2 = new Biquad();
            double ph = 0, phHorn = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Pow(Math.Min(1.0, t / 0.12), 0.75) * Math.Exp(-Math.Max(0.0, t - 0.38) * 2.4);
                double f0 = 74.0 + Math.Sin(u * Math.PI) * 30.0 - u * 20.0;
                ph += 2.0 * Math.PI * f0 / SR;
                phHorn += 2.0 * Math.PI * (110.0 - u * 8.0) / SR;
                double glottal = Math.Tanh(Math.Sin(ph) * 2.3 + Math.Sin(ph * 2.0) * 0.75) + NextNoise(rng) * 0.48;
                f1.SetBandPass(320.0 + Math.Sin(u * Math.PI) * 200.0, 3.0);
                f2.SetBandPass(860.0 + Math.Sin(u * Math.PI) * 380.0, 3.4);
                double horn = BrassWave(phHorn, 0.85) * 0.42;
                buf[i] = (f1.Process(glottal) * 1.2 + f2.Process(glottal) * 0.85 + horn) * env;
            }
            AddRoomReverb(buf, 0.34, 0.60);
            NormalizeAndWrite(Path.Combine(outDir, "boss_roar.wav"), buf, 0.94);
        }

        // 22-27. ELEMENTAL SPELL CHARGES (DD Apprentice Mana-Channeling Swells)
        {
            // 22. CHARGE FIRE
            int n = (int)(SR * 0.70);
            double[] buf = new double[n];
            Biquad lpDraft = new Biquad();
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double u = (double)i / n;
                double swell = Math.Pow(u, 1.1) * (1.0 - Math.Pow(Math.Max(0.0, (u - 0.88) / 0.12), 2.0));
                lpDraft.SetLowPass(150.0 + u * 360.0, 0.9);
                ph += 2.0 * Math.PI * (58.0 + u * 52.0) / SR;
                buf[i] = (lpDraft.Process(NextNoise(rng)) * 1.9 + Math.Sin(ph) * 0.45) * swell;
            }
            AddRoomReverb(buf, 0.22, 0.44);
            NormalizeAndWrite(Path.Combine(outDir, "charge_fire.wav"), buf, 0.86);
        }
        {
            // 23. CHARGE FROST
            int n = (int)(SR * 0.70);
            double[] buf = new double[n];
            Biquad bpWind = new Biquad();
            double[] freqs = { 783.99, 1046.50, 1567.98, 2093.0 };
            double[] phs = new double[freqs.Length];
            for (int i = 0; i < n; i++)
            {
                double u = (double)i / n;
                double swell = Math.Pow(u, 1.1) * (1.0 - Math.Pow(Math.Max(0.0, (u - 0.88) / 0.12), 2.0));
                bpWind.SetBandPass(900.0 + u * 1800.0, 2.2);
                double shim = 0.0;
                for (int k = 0; k < freqs.Length; k++)
                {
                    phs[k] += 2.0 * Math.PI * (freqs[k] * (0.88 + u * 0.22)) / SR;
                    shim += Math.Sin(phs[k]) * (0.26 / (1.0 + k * 0.28));
                }
                buf[i] = (bpWind.Process(NextNoise(rng)) * 0.58 + shim) * swell;
            }
            AddRoomReverb(buf, 0.28, 0.52);
            NormalizeAndWrite(Path.Combine(outDir, "charge_frost.wav"), buf, 0.84);
        }
        {
            // 24. CHARGE LIGHTNING
            int n = (int)(SR * 0.70);
            double[] buf = new double[n];
            Biquad bpZap = new Biquad();
            bpZap.SetBandPass(2000.0, 1.2);
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double swell = Math.Pow(u, 1.05) * (1.0 - Math.Pow(Math.Max(0.0, (u - 0.88) / 0.12), 2.0));
                double f = 100.0 + u * 240.0 + 14.0 * Math.Sin(t * 130.0);
                ph1 += 2.0 * Math.PI * f / SR;
                ph2 += 2.0 * Math.PI * (f * 2.0) / SR;
                double coil = Math.Tanh((Math.Sin(ph1) * 0.8 + Math.Sin(ph2) * 0.42) * (1.3 + u * 1.4)) * 0.42;
                double snap = (rng.NextDouble() > (0.992 - u * 0.012)) ? NextNoise(rng) * 3.2 : NextNoise(rng) * 0.22;
                buf[i] = (coil + bpZap.Process(snap) * 0.75) * swell;
            }
            AddRoomReverb(buf, 0.20, 0.44);
            NormalizeAndWrite(Path.Combine(outDir, "charge_lightning.wav"), buf, 0.86);
        }
        {
            // 25. CHARGE POISON (deep dark miasma swell — no dribbling!)
            int n = (int)(SR * 0.66);
            double[] buf = new double[n];
            Biquad bpMiasma = new Biquad();
            Biquad lpSub = new Biquad();
            lpSub.SetLowPass(220.0, 1.1);
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double swell = Math.Pow(u, 0.95) * (1.0 - Math.Pow(Math.Max(0.0, (u - 0.88) / 0.12), 2.0));
                bpMiasma.SetBandPass(340.0 + u * 440.0, 1.3);
                ph1 += 2.0 * Math.PI * (84.0 + u * 34.0) / SR;
                ph2 += 2.0 * Math.PI * (126.0 + u * 50.0) / SR;
                double nz = NextNoise(rng);
                buf[i] = Math.Tanh((bpMiasma.Process(nz) * 0.88 + (Math.Sin(ph1) * 0.54 + Math.Sin(ph2) * 0.24) * (0.82 + 0.18 * Math.Sin(t * 15.0)) + lpSub.Process(nz) * 0.92) * 1.1) * (0.28 + 0.72 * swell);
            }
            AddRoomReverb(buf, 0.20, 0.42);
            NormalizeAndWrite(Path.Combine(outDir, "charge_poison.wav"), buf, 0.82);
        }
        {
            // 26. CHARGE ARCANE (DD Apprentice Mana-Staff Charge): glowing harmonic crystal chord swell
            int n = (int)(SR * 0.70);
            double[] buf = new double[n];
            Biquad bpAir = new Biquad();
            double[] freqs = { 261.63, 392.00, 523.25, 659.25, 1046.50 };
            double[] phs = new double[freqs.Length];
            for (int i = 0; i < n; i++)
            {
                double u = (double)i / n;
                double swell = Math.Pow(u, 1.1) * (1.0 - Math.Pow(Math.Max(0.0, (u - 0.88) / 0.12), 2.0));
                double chord = 0.0;
                for (int k = 0; k < freqs.Length; k++)
                {
                    phs[k] += 2.0 * Math.PI * (freqs[k] * (0.88 + u * 0.24)) / SR;
                    chord += Math.Sin(phs[k]) * (0.26 / (1.0 + k * 0.22));
                }
                bpAir.SetBandPass(700.0 + u * 1800.0, 2.2);
                buf[i] = (chord + bpAir.Process(NextNoise(rng)) * 0.42) * swell;
            }
            AddRoomReverb(buf, 0.30, 0.54);
            NormalizeAndWrite(Path.Combine(outDir, "charge_arcane.wav"), buf, 0.84);
        }
        {
            // 27. CHARGE VOID
            int n = (int)(SR * 0.78);
            double[] buf = new double[n];
            Biquad lp = new Biquad();
            lp.SetLowPass(220.0, 1.1);
            double ph1 = 0, ph2 = 0, ph3 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double swell = Math.Pow(u, 1.1) * (1.0 - Math.Pow(Math.Max(0.0, (u - 0.88) / 0.12), 2.0));
                double throb = 0.74 + 0.26 * Math.Sin(2.0 * Math.PI * (3.5 + u * 4.2) * t);
                ph1 += 2.0 * Math.PI * (46.0 + u * 14.0) / SR;
                ph2 += 2.0 * Math.PI * (47.2 + u * 14.5) / SR;
                ph3 += 2.0 * Math.PI * (92.0 + u * 28.0) / SR;
                buf[i] = ((Math.Sin(ph1) * 0.70 + Math.Sin(ph2) * 0.55 + Math.Sin(ph3) * 0.22) * throb + lp.Process(NextNoise(rng)) * 0.70) * swell;
            }
            AddRoomReverb(buf, 0.34, 0.58);
            NormalizeAndWrite(Path.Combine(outDir, "charge_void.wav"), buf, 0.90);
        }
        {
            // 28. CAST VOID
            int n = (int)(SR * 0.72);
            double[] buf = new double[n];
            Biquad lp = new Biquad();
            lp.SetLowPass(240.0, 1.0);
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double env = Math.Pow(Math.Min(1.0, t / 0.055), 0.7) * Math.Exp(-t * 3.1);
                double f0 = 64.0 * Math.Exp(-t * 2.2) + 38.0;
                ph1 += 2.0 * Math.PI * f0 / SR;
                ph2 += 2.0 * Math.PI * (f0 * 1.498) / SR;
                buf[i] = ((Math.Sin(ph1) * 0.85 + Math.Sin(ph2) * 0.42) * (0.78 + 0.22 * Math.Sin(t * 24.0)) + lp.Process(NextNoise(rng)) * 0.82) * env;
            }
            AddRoomReverb(buf, 0.36, 0.60);
            NormalizeAndWrite(Path.Combine(outDir, "cast_void.wav"), buf, 0.92);
        }
        {
            // 29. HIT VOID
            int n = (int)(SR * 0.74);
            double[] buf = new double[n];
            Biquad lp = new Biquad();
            lp.SetLowPass(205.0, 0.9);
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double f0 = 86.0 * Math.Exp(-t * 9.0) + 38.0;
                ph1 += 2.0 * Math.PI * f0 / SR;
                ph2 += 2.0 * Math.PI * (f0 * 1.015) / SR;
                buf[i] = (Math.Sin(ph1) * 0.9 + Math.Sin(ph2) * 0.55) * Math.Exp(-t * 3.5) + lp.Process(NextNoise(rng)) * Math.Exp(-t * 4.6) * 1.35;
            }
            AddRoomReverb(buf, 0.36, 0.60);
            NormalizeAndWrite(Path.Combine(outDir, "hit_void.wav"), buf, 0.94);
        }

        // 30-34. MOVEMENT & SURVIVAL (Surface-aware footsteps, athletic jump, grounded landings)
        {
            // 30a. FOOTSTEP STONE (Left boot: armored leather heel-toe on dungeon masonry + subtle gear shift)
            int n = (int)(SR * 0.17);
            double[] buf = new double[n];
            Biquad lpHeel = new Biquad();
            lpHeel.SetLowPass(320.0, 0.95);
            Biquad bpTap = new Biquad();
            bpTap.SetBandPass(620.0, 1.8);
            Biquad bpGrit = new Biquad();
            bpGrit.SetBandPass(1380.0, 1.6);
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double tToe = Math.Max(0.0, t - 0.036);
                ph1 += 2.0 * Math.PI * (112.0 * Math.Exp(-t * 36.0) + 48.0) / SR;
                ph2 += 2.0 * Math.PI * (145.0 * Math.Exp(-tToe * 42.0) + 62.0) / SR;
                double nz = NextNoise(rng);
                double heel = Math.Sin(ph1) * Math.Exp(-t * 30.0) * 0.85
                            + lpHeel.Process(nz) * Math.Exp(-t * 28.0) * 1.25
                            + bpTap.Process(nz) * Math.Exp(-t * 46.0) * 0.72;
                double toe = (t >= 0.036) ? (Math.Sin(ph2) * Math.Exp(-tToe * 38.0) * 0.42 + bpGrit.Process(nz) * Math.Exp(-tToe * 52.0) * 0.46) : 0.0;
                buf[i] = heel + toe;
            }
            AddRoomReverb(buf, 0.11, 0.30);
            NormalizeAndWrite(Path.Combine(outDir, "footstep_stone.wav"), buf, 0.84);
        }
        {
            // 30b. FOOTSTEP STONE 2 (Right boot alternate stride for natural non-robotic cadence)
            int n = (int)(SR * 0.17);
            double[] buf = new double[n];
            Biquad lpHeel = new Biquad();
            lpHeel.SetLowPass(295.0, 0.95);
            Biquad bpTap = new Biquad();
            bpTap.SetBandPass(540.0, 1.9);
            Biquad bpGrit = new Biquad();
            bpGrit.SetBandPass(1220.0, 1.6);
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double tToe = Math.Max(0.0, t - 0.042);
                ph1 += 2.0 * Math.PI * (100.0 * Math.Exp(-t * 34.0) + 44.0) / SR;
                ph2 += 2.0 * Math.PI * (132.0 * Math.Exp(-tToe * 40.0) + 56.0) / SR;
                double nz = NextNoise(rng);
                double heel = Math.Sin(ph1) * Math.Exp(-t * 28.0) * 0.82
                            + lpHeel.Process(nz) * Math.Exp(-t * 26.0) * 1.22
                            + bpTap.Process(nz) * Math.Exp(-t * 44.0) * 0.68;
                double toe = (t >= 0.042) ? (Math.Sin(ph2) * Math.Exp(-tToe * 36.0) * 0.44 + bpGrit.Process(nz) * Math.Exp(-tToe * 50.0) * 0.42) : 0.0;
                buf[i] = heel + toe;
            }
            AddRoomReverb(buf, 0.11, 0.30);
            NormalizeAndWrite(Path.Combine(outDir, "footstep_stone_2.wav"), buf, 0.84);
        }
        {
            // 30c. FOOTSTEP WOOD (Warm hollow oak cabin floorboard stride - left)
            int n = (int)(SR * 0.19);
            double[] buf = new double[n];
            Biquad bpWood = new Biquad();
            bpWood.SetBandPass(220.0, 2.6);
            Biquad bpKnock = new Biquad();
            bpKnock.SetBandPass(640.0, 2.2);
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double tToe = Math.Max(0.0, t - 0.038);
                ph1 += 2.0 * Math.PI * (92.0 * Math.Exp(-t * 22.0) + 64.0) / SR;
                ph2 += 2.0 * Math.PI * (186.0 * Math.Exp(-t * 32.0) + 128.0) / SR;
                double nz = NextNoise(rng);
                double plank = (Math.Sin(ph1) * 0.82 + Math.Sin(ph2) * 0.36) * Math.Exp(-t * 24.0);
                double body = bpWood.Process(nz) * Math.Exp(-t * 26.0) * 1.45;
                double sole = bpKnock.Process(nz) * Math.Exp(-t * 48.0) * 0.55;
                double toe = (t >= 0.038) ? (Math.Sin(2.0 * Math.PI * 118.0 * tToe) * Math.Exp(-tToe * 34.0) * 0.36) : 0.0;
                buf[i] = plank + body + sole + toe;
            }
            AddRoomReverb(buf, 0.12, 0.28);
            NormalizeAndWrite(Path.Combine(outDir, "footstep_wood.wav"), buf, 0.82);
        }
        {
            // 30d. FOOTSTEP WOOD 2 (Warm hollow oak cabin floorboard stride - right)
            int n = (int)(SR * 0.19);
            double[] buf = new double[n];
            Biquad bpWood = new Biquad();
            bpWood.SetBandPass(248.0, 2.5);
            Biquad bpKnock = new Biquad();
            bpKnock.SetBandPass(580.0, 2.2);
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double tToe = Math.Max(0.0, t - 0.042);
                ph1 += 2.0 * Math.PI * (84.0 * Math.Exp(-t * 21.0) + 58.0) / SR;
                ph2 += 2.0 * Math.PI * (168.0 * Math.Exp(-t * 30.0) + 116.0) / SR;
                double nz = NextNoise(rng);
                double plank = (Math.Sin(ph1) * 0.82 + Math.Sin(ph2) * 0.34) * Math.Exp(-t * 23.0);
                double body = bpWood.Process(nz) * Math.Exp(-t * 25.0) * 1.40;
                double sole = bpKnock.Process(nz) * Math.Exp(-t * 46.0) * 0.50;
                double toe = (t >= 0.042) ? (Math.Sin(2.0 * Math.PI * 108.0 * tToe) * Math.Exp(-tToe * 34.0) * 0.34) : 0.0;
                buf[i] = plank + body + sole + toe;
            }
            AddRoomReverb(buf, 0.12, 0.28);
            NormalizeAndWrite(Path.Combine(outDir, "footstep_wood_2.wav"), buf, 0.82);
        }
        {
            // 30e. FOOTSTEP GRASS (Soft meadow earth thump + crisp brushed grass crunch - left)
            int n = (int)(SR * 0.18);
            double[] buf = new double[n];
            Biquad lpSoil = new Biquad();
            lpSoil.SetLowPass(220.0, 0.9);
            Biquad bpGrass = new Biquad();
            bpGrass.SetBandPass(1350.0, 1.15);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                ph += 2.0 * Math.PI * (82.0 * Math.Exp(-t * 28.0) + 42.0) / SR;
                double nz = NextNoise(rng);
                double soil = Math.Sin(ph) * Math.Exp(-t * 26.0) * 0.62 + lpSoil.Process(nz) * Math.Exp(-t * 24.0) * 1.15;
                double brushEnv = Math.Sin(Math.Pow(u, 0.72) * Math.PI);
                double grass = bpGrass.Process(nz) * brushEnv * 0.78;
                buf[i] = soil + grass;
            }
            NormalizeAndWrite(Path.Combine(outDir, "footstep_grass.wav"), buf, 0.76);
        }
        {
            // 30f. FOOTSTEP GRASS 2 (Alternate meadow grass/earth step - right)
            int n = (int)(SR * 0.18);
            double[] buf = new double[n];
            Biquad lpSoil = new Biquad();
            lpSoil.SetLowPass(205.0, 0.9);
            Biquad bpGrass = new Biquad();
            bpGrass.SetBandPass(1180.0, 1.15);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                ph += 2.0 * Math.PI * (76.0 * Math.Exp(-t * 26.0) + 39.0) / SR;
                double nz = NextNoise(rng);
                double soil = Math.Sin(ph) * Math.Exp(-t * 25.0) * 0.60 + lpSoil.Process(nz) * Math.Exp(-t * 23.0) * 1.10;
                double brushEnv = Math.Sin(Math.Pow(u, 0.78) * Math.PI);
                double grass = bpGrass.Process(nz) * brushEnv * 0.74;
                buf[i] = soil + grass;
            }
            NormalizeAndWrite(Path.Combine(outDir, "footstep_grass_2.wav"), buf, 0.76);
        }
        {
            // 31. DASH WHOOSH (DD Heroic Sprint/Roll)
            int n = (int)(SR * 0.26);
            double[] buf = new double[n];
            Biquad bp = new Biquad();
            for (int i = 0; i < n; i++)
            {
                double u = (double)i / n;
                double env = Math.Sin(Math.Pow(u, 0.72) * Math.PI);
                bp.SetBandPass(280.0 + Math.Sin(u * Math.PI) * 980.0, 1.4);
                buf[i] = bp.Process(NextNoise(rng)) * env * 1.5;
            }
            AddRoomReverb(buf, 0.14, 0.34);
            NormalizeAndWrite(Path.Combine(outDir, "dash_whoosh.wav"), buf, 0.86);
        }
        {
            // 32. JUMP WHOOSH (Upgraded DD Heroic Leap: athletic boot push-off + warm upward cloth/air lift)
            int n = (int)(SR * 0.27);
            double[] buf = new double[n];
            Biquad lpPush = new Biquad();
            lpPush.SetLowPass(280.0, 1.0);
            Biquad bpLift = new Biquad();
            double phPush = 0, phSpring = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double nz = NextNoise(rng);
                phPush += 2.0 * Math.PI * (96.0 + 92.0 * Math.Min(1.0, t / 0.08)) / SR;
                phSpring += 2.0 * Math.PI * (150.0 + 135.0 * u) / SR;
                double pushOff = (Math.Sin(phPush) * 0.78 + lpPush.Process(nz) * 1.25) * Math.Exp(-t * 28.0);
                double liftEnv = Math.Sin(Math.Pow(u, 0.65) * Math.PI);
                bpLift.SetBandPass(280.0 + u * 660.0, 1.35);
                double whoosh = (bpLift.Process(nz) * 1.35 + Math.Sin(phSpring) * 0.16 * Math.Exp(-t * 9.0)) * liftEnv;
                buf[i] = pushOff + whoosh;
            }
            AddRoomReverb(buf, 0.12, 0.30);
            NormalizeAndWrite(Path.Combine(outDir, "jump_whoosh.wav"), buf, 0.86);
        }
        {
            // 32b. LAND STONE (Grounded two-boot landing thud on dungeon stone + subtle armor settle)
            int n = (int)(SR * 0.26);
            double[] buf = new double[n];
            Biquad lpImpact = new Biquad();
            lpImpact.SetLowPass(300.0, 0.9);
            Biquad bpScuff = new Biquad();
            bpScuff.SetBandPass(960.0, 1.5);
            double ph1 = 0, ph2 = 0, phGear = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double t2 = Math.Max(0.0, t - 0.022);
                ph1 += 2.0 * Math.PI * (102.0 * Math.Exp(-t * 26.0) + 42.0) / SR;
                ph2 += 2.0 * Math.PI * (88.0 * Math.Exp(-t2 * 28.0) + 38.0) / SR;
                phGear += 2.0 * Math.PI * 860.0 / SR;
                double nz = NextNoise(rng);
                double b1 = Math.Sin(ph1) * Math.Exp(-t * 20.0) * 1.05 + lpImpact.Process(nz) * Math.Exp(-t * 18.0) * 1.65;
                double b2 = (t >= 0.022) ? (Math.Sin(ph2) * Math.Exp(-t2 * 24.0) * 0.58 + bpScuff.Process(nz) * Math.Exp(-t2 * 34.0) * 0.55) : 0.0;
                double gear = Math.Sin(phGear) * Math.Exp(-t * 26.0) * 0.09;
                buf[i] = b1 + b2 + gear;
            }
            AddRoomReverb(buf, 0.16, 0.36);
            NormalizeAndWrite(Path.Combine(outDir, "land_stone.wav"), buf, 0.90);
        }
        {
            // 32c. LAND SOFT (Warm grounded landing on oak cabin floorboards or meadow turf)
            int n = (int)(SR * 0.24);
            double[] buf = new double[n];
            Biquad lpThump = new Biquad();
            lpThump.SetLowPass(240.0, 0.95);
            Biquad bpTurf = new Biquad();
            bpTurf.SetBandPass(740.0, 1.3);
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double t2 = Math.Max(0.0, t - 0.024);
                ph1 += 2.0 * Math.PI * (88.0 * Math.Exp(-t * 22.0) + 40.0) / SR;
                ph2 += 2.0 * Math.PI * (142.0 * Math.Exp(-t2 * 26.0) + 66.0) / SR;
                double nz = NextNoise(rng);
                double thump = Math.Sin(ph1) * Math.Exp(-t * 19.0) * 0.95 + lpThump.Process(nz) * Math.Exp(-t * 17.0) * 1.50;
                double settle = (t >= 0.024) ? (Math.Sin(ph2) * Math.Exp(-t2 * 28.0) * 0.40 + bpTurf.Process(nz) * Math.Exp(-t2 * 30.0) * 0.45) : 0.0;
                buf[i] = thump + settle;
            }
            AddRoomReverb(buf, 0.12, 0.28);
            NormalizeAndWrite(Path.Combine(outDir, "land_soft.wav"), buf, 0.86);
        }
        {
            // 33. PLAYER HURT
            int n = (int)(SR * 0.28);
            double[] buf = new double[n];
            Biquad lp = new Biquad();
            lp.SetLowPass(340.0, 0.9);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                ph += 2.0 * Math.PI * (140.0 * Math.Exp(-t * 22.0) + 54.0) / SR;
                buf[i] = Math.Sin(ph) * Math.Exp(-t * 16.0) * 1.0 + lp.Process(NextNoise(rng)) * Math.Exp(-t * 20.0) * 1.35;
            }
            AddRoomReverb(buf, 0.16, 0.36);
            NormalizeAndWrite(Path.Combine(outDir, "player_hurt.wav"), buf, 0.90);
        }
        {
            // 34. POTION DRINK (DD Healing Aura Swell + Warm Crystal Chime)
            int n = (int)(SR * 0.56);
            double[] buf = new double[n];
            double[] notes = { 523.25, 659.25, 783.99, 1046.5 };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double v = 0.0;
                for (int k = 0; k < notes.Length; k++)
                {
                    v += CrystalBell(t - k * 0.065, notes[k], 7.0) * 0.38;
                }
                buf[i] = v;
            }
            AddRoomReverb(buf, 0.28, 0.50);
            NormalizeAndWrite(Path.Combine(outDir, "potion_drink.wav"), buf, 0.86);
        }

        // ── SIGNATURE DUNGEON DEFENDERS LOOT, UI, WAVE & PROGRESSION SFX ──

        // 35. PICKUP GOLD (Iconic DD Mana Gem / Coin Pickup): bright two-note crystal sparkle
        {
            int n = (int)(SR * 0.32);
            double[] buf = new double[n];
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                buf[i] = CrystalBell(t, 880.0, 12.0) * 0.65
                       + CrystalBell(t - 0.055, 1318.51, 10.5) * 0.78
                       + CrystalBell(t - 0.09, 1760.0, 14.0) * 0.32;
            }
            AddRoomReverb(buf, 0.22, 0.42);
            NormalizeAndWrite(Path.Combine(outDir, "pickup_gold.wav"), buf, 0.86);
        }

        // 36. PICKUP ITEM (DD Rare Equipment Drop Pickup): gilded 4-note ascending harp-crystal arpeggio
        {
            int n = (int)(SR * 0.58);
            double[] buf = new double[n];
            double[] notes = { 587.33, 739.99, 880.00, 1174.66 };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double v = 0.0;
                for (int k = 0; k < notes.Length; k++)
                {
                    v += CrystalBell(t - k * 0.055, notes[k], 6.5) * 0.48;
                }
                buf[i] = v;
            }
            AddRoomReverb(buf, 0.28, 0.50);
            NormalizeAndWrite(Path.Combine(outDir, "pickup_item.wav"), buf, 0.88);
        }

        // 37. CHEST OPEN (DD Wave Chest): wooden latch clunk + triumphant golden treasure chord shimmer
        {
            int n = (int)(SR * 0.92);
            double[] buf = new double[n];
            Biquad lpWood = new Biquad();
            lpWood.SetLowPass(380.0, 1.1);
            double[] chord = { 523.25, 659.25, 783.99, 1046.50, 1318.51, 1567.98 };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double latch = (Math.Sin(2.0 * Math.PI * 145.0 * t) * 0.8 + lpWood.Process(NextNoise(rng)) * 1.2) * Math.Exp(-t * 28.0);
                double fanfare = 0.0;
                for (int k = 0; k < chord.Length; k++)
                {
                    fanfare += CrystalBell(t - (0.08 + k * 0.048), chord[k], 4.2 + k * 0.4) * 0.36;
                }
                buf[i] = latch + fanfare;
            }
            AddRoomReverb(buf, 0.34, 0.56);
            NormalizeAndWrite(Path.Combine(outDir, "chest_open.wav"), buf, 0.90);
        }

        // 38. LEVEL UP (Iconic DD Hero Level Up!): heroic brass-horn + crystal choir rising major fanfare
        {
            int n = (int)(SR * 1.38);
            double[] buf = new double[n];
            double[] arp = { 261.63, 329.63, 392.00, 523.25, 659.25, 783.99, 1046.50 };
            double phH1 = 0, phH2 = 0, phH3 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double sparkle = 0.0;
                for (int k = 0; k < arp.Length; k++)
                {
                    sparkle += CrystalBell(t - k * 0.075, arp[k], 3.4 + k * 0.25) * 0.34;
                }
                // Triumphant brass chord swelling at 0.25s
                double bt = Math.Max(0.0, t - 0.22);
                double bEnv = (t >= 0.22) ? Math.Pow(Math.Min(1.0, bt / 0.14), 0.8) * Math.Exp(-Math.Max(0.0, bt - 0.45) * 3.0) : 0.0;
                phH1 += 2.0 * Math.PI * 261.63 / SR;
                phH2 += 2.0 * Math.PI * 392.00 / SR;
                phH3 += 2.0 * Math.PI * 523.25 / SR;
                double brass = (BrassWave(phH1, 0.9) * 0.55 + BrassWave(phH2, 0.85) * 0.45 + BrassWave(phH3, 0.8) * 0.40) * bEnv * 0.55;
                buf[i] = sparkle + brass;
            }
            AddRoomReverb(buf, 0.36, 0.58);
            NormalizeAndWrite(Path.Combine(outDir, "level_up.wav"), buf, 0.92);
        }

        // 39. ROOM CLEAR (Iconic DD Wave Complete!): bold Tavern Victory Horn + warm resonant bell chord
        {
            int n = (int)(SR * 1.25);
            double[] buf = new double[n];
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                // Two-note heroic horn call: G3 (196Hz) -> C4 (261.63Hz)
                double fHorn = (t < 0.22) ? 196.00 : 261.63;
                double hEnv = Math.Pow(Math.Min(1.0, t / 0.05), 0.7) * Math.Exp(-Math.Max(0.0, t - 0.48) * 3.2);
                ph1 += 2.0 * Math.PI * fHorn / SR;
                ph2 += 2.0 * Math.PI * (fHorn * 1.5) / SR;
                double horn = (BrassWave(ph1, 0.92) * 0.72 + BrassWave(ph2, 0.80) * 0.38) * hEnv * 0.65;
                double bells = CrystalBell(t - 0.22, 523.25, 3.6) * 0.42
                             + CrystalBell(t - 0.28, 659.25, 3.8) * 0.36
                             + CrystalBell(t - 0.34, 783.99, 4.0) * 0.36
                             + CrystalBell(t - 0.40, 1046.50, 4.2) * 0.32;
                buf[i] = horn + bells;
            }
            AddRoomReverb(buf, 0.34, 0.56);
            NormalizeAndWrite(Path.Combine(outDir, "room_clear.wav"), buf, 0.92);
        }

        // 40. ENEMY DEATH (DD Goblin/Orc Defeat): punchy fantasy pop-poof + subtle mana-orb drop chime
        {
            int n = (int)(SR * 0.36);
            double[] buf = new double[n];
            Biquad lpPoof = new Biquad();
            lpPoof.SetLowPass(520.0, 1.0);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                ph += 2.0 * Math.PI * (185.0 * Math.Exp(-t * 14.0) + 54.0) / SR;
                double poof = Math.Sin(ph) * Math.Exp(-t * 14.0) * 0.88 + lpPoof.Process(NextNoise(rng)) * Math.Exp(-t * 18.0) * 1.25;
                double manaDrop = CrystalBell(t - 0.05, 987.77, 15.0) * 0.26;
                buf[i] = poof + manaDrop;
            }
            AddRoomReverb(buf, 0.16, 0.36);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_death.wav"), buf, 0.86);
        }

        // 41. SPELL CYCLE (DD Action Wheel Swap): snappy crystalline click-chime
        {
            int n = (int)(SR * 0.18);
            double[] buf = new double[n];
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                buf[i] = CrystalBell(t, 783.99, 24.0) * 0.55 + CrystalBell(t - 0.03, 1174.66, 22.0) * 0.50;
            }
            NormalizeAndWrite(Path.Combine(outDir, "spell_cycle.wav"), buf, 0.78);
        }

        // 42. UI CLICK (DD Tavern Wooden & Gold Button Tap): warm crisp wood knock + tiny chime
        {
            int n = (int)(SR * 0.10);
            double[] buf = new double[n];
            Biquad bpWood = new Biquad();
            bpWood.SetBandPass(740.0, 2.8);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                ph += 2.0 * Math.PI * (340.0 * Math.Exp(-t * 45.0) + 160.0) / SR;
                buf[i] = Math.Sin(ph) * Math.Exp(-t * 42.0) * 0.85
                       + bpWood.Process(NextNoise(rng)) * Math.Exp(-t * 58.0) * 0.80
                       + CrystalBell(t, 1318.5, 42.0) * 0.16;
            }
            NormalizeAndWrite(Path.Combine(outDir, "ui_click.wav"), buf, 0.78);
        }

        // 43. DOOR OPEN & 44. GATE SLIDE (DD Dungeon Portcullis & Stone Slab)
        {
            int n = (int)(SR * 0.58);
            double[] buf = new double[n];
            Biquad lp = new Biquad();
            lp.SetLowPass(280.0, 1.0);
            Biquad bpMetal = new Biquad();
            bpMetal.SetBandPass(640.0, 3.0);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Sin(u * Math.PI);
                double nz = NextNoise(rng);
                ph += 2.0 * Math.PI * (74.0 + Math.Sin(t * 28.0) * 10.0) / SR;
                double grind = lp.Process(nz) * 1.45 + bpMetal.Process(nz) * 0.55 + Math.Sin(ph) * 0.35;
                double clunk = (t > 0.42) ? Math.Sin(2.0 * Math.PI * 95.0 * (t - 0.42)) * Math.Exp(-(t - 0.42) * 26.0) * 1.1 : 0.0;
                buf[i] = grind * env + clunk;
            }
            AddRoomReverb(buf, 0.28, 0.50);
            NormalizeAndWrite(Path.Combine(outDir, "door_open.wav"), buf, 0.86);
        }
        {
            int n = (int)(SR * 0.88);
            double[] buf = new double[n];
            Biquad lp = new Biquad();
            lp.SetLowPass(240.0, 1.0);
            Biquad bpGrind = new Biquad();
            bpGrind.SetBandPass(420.0, 2.2);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Pow(Math.Sin(u * Math.PI), 0.75);
                double nz = NextNoise(rng);
                ph += 2.0 * Math.PI * (58.0 + u * 18.0) / SR;
                double clank = (t > 0.70) ? Math.Sin(2.0 * Math.PI * 82.0 * (t - 0.70)) * Math.Exp(-(t - 0.70) * 18.0) * 1.25 : 0.0;
                buf[i] = (lp.Process(nz) * 1.65 + bpGrind.Process(nz) * 0.85 + Math.Sin(ph) * 0.40) * env + clank;
            }
            AddRoomReverb(buf, 0.32, 0.56);
            NormalizeAndWrite(Path.Combine(outDir, "gate_slide.wav"), buf, 0.90);
        }

        // 45. PLAYER DEATH (DD Hero Down): dramatic descending minor brass horn + deep bell toll
        {
            int n = (int)(SR * 1.28);
            double[] buf = new double[n];
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double f = (t < 0.34) ? 220.0 : ((t < 0.68) ? 196.0 : 164.81);
                double env = Math.Pow(Math.Min(1.0, t / 0.06), 0.7) * Math.Exp(-Math.Max(0.0, t - 0.62) * 2.6);
                ph1 += 2.0 * Math.PI * f / SR;
                ph2 += 2.0 * Math.PI * (f * 0.5) / SR;
                double horn = (BrassWave(ph1, 0.75) * 0.60 + BrassWave(ph2, 0.65) * 0.55) * env;
                double toll = CrystalBell(t, 146.83, 2.2) * 0.55;
                buf[i] = horn + toll;
            }
            AddRoomReverb(buf, 0.38, 0.62);
            NormalizeAndWrite(Path.Combine(outDir, "player_death.wav"), buf, 0.92);
        }

        // 46. AMBIENT TORCH FIRE: warm Tavern/Dungeon hearth rumble & gentle crackles
        {
            string ambDir = Path.GetFullPath(Path.Combine(outDir, "..", "ambient"));
            int n = (int)(SR * 3.5);
            double[] buf = new double[n];
            Biquad lpRumble = new Biquad();
            lpRumble.SetLowPass(170.0, 0.75);
            Biquad bpCrack = new Biquad();
            bpCrack.SetBandPass(840.0, 1.6);
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double swell = 0.80 + 0.20 * Math.Sin(2.0 * Math.PI * (t / 3.5) * 3.0);
                double nz = NextNoise(rng);
                double rumble = lpRumble.Process(nz) * 1.9 * swell;
                double pop = (rng.NextDouble() > 0.9965) ? NextNoise(rng) * 3.0 : 0.0;
                buf[i] = rumble + bpCrack.Process(pop) * 0.55;
            }
            NormalizeAndWrite(Path.Combine(ambDir, "amb_torch_fire.wav"), buf, 0.72);
        }

        // ── ARCHETYPE ENEMY VOICES, HURT REACTIONS, DEATHS & FOOTSTEPS ──

        // 47. ENEMY HURT BONE: dry skeletal bone clack & hollow ribcage rattle
        {
            int n = (int)(SR * 0.24);
            double[] buf = new double[n];
            Biquad bp1 = new Biquad(); bp1.SetBandPass(520.0, 4.2);
            Biquad bp2 = new Biquad(); bp2.SetBandPass(890.0, 4.6);
            double[] hitTimes = { 0.0, 0.042, 0.095 };
            double[] freqs = { 460.0, 680.0, 540.0 };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double v = 0.0;
                double nz = NextNoise(rng);
                for (int k = 0; k < hitTimes.Length; k++)
                {
                    double dt = t - hitTimes[k];
                    if (dt >= 0.0)
                    {
                        double decay = Math.Exp(-dt * (42.0 + k * 8.0));
                        double w = 1.0 - k * 0.22;
                        v += (Math.Sin(2.0 * Math.PI * freqs[k] * dt) * 0.55 + Math.Sin(2.0 * Math.PI * freqs[k] * 1.62 * dt) * 0.28) * decay * w;
                        v += (bp1.Process(nz) * 0.75 + bp2.Process(nz) * 0.55) * Math.Exp(-dt * 54.0) * w;
                    }
                }
                buf[i] = v;
            }
            AddRoomReverb(buf, 0.14, 0.32);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_hurt_bone.wav"), buf, 0.84);
        }

        // 48. ENEMY HURT FLESH: low-mid guttural monster/goblin/brute pain grunt
        {
            int n = (int)(SR * 0.26);
            double[] buf = new double[n];
            Biquad f1 = new Biquad();
            Biquad f2 = new Biquad();
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Pow(Math.Min(1.0, t / 0.025), 0.7) * Math.Exp(-t * 9.2);
                double f0 = 158.0 - u * 56.0 + Math.Sin(t * 42.0) * 6.0;
                ph += 2.0 * Math.PI * f0 / SR;
                double glottal = Math.Tanh(Math.Sin(ph) * 2.2 + Math.Sin(ph * 2.0) * 0.75) + NextNoise(rng) * 0.32;
                f1.SetBandPass(420.0 - u * 90.0, 2.8);
                f2.SetBandPass(890.0 - u * 160.0, 3.2);
                buf[i] = (f1.Process(glottal) * 1.35 + f2.Process(glottal) * 0.72) * env;
            }
            AddRoomReverb(buf, 0.14, 0.32);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_hurt_flesh.wav"), buf, 0.84);
        }

        // 49. ENEMY HURT CHITIN: hollow insectoid carapace crack + short low-mid hiss
        {
            int n = (int)(SR * 0.25);
            double[] buf = new double[n];
            Biquad bpShell = new Biquad(); bpShell.SetBandPass(640.0, 3.4);
            Biquad bpHiss = new Biquad(); bpHiss.SetBandPass(1180.0, 1.8);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double nz = NextNoise(rng);
                ph += 2.0 * Math.PI * (310.0 * Math.Exp(-t * 36.0) + 125.0) / SR;
                double crack = (Math.Sin(ph) * 0.78 + bpShell.Process(nz) * 1.45) * Math.Exp(-t * 38.0);
                double tH = Math.Max(0.0, t - 0.025);
                double hiss = (t >= 0.025) ? bpHiss.Process(nz) * Math.Exp(-tH * 14.0) * 0.92 : 0.0;
                buf[i] = crack + hiss;
            }
            AddRoomReverb(buf, 0.14, 0.32);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_hurt_chitin.wav"), buf, 0.84);
        }

        // 50. ENEMY HURT STONE: heavy resonant granite/armor clang + rock chip
        {
            int n = (int)(SR * 0.30);
            double[] buf = new double[n];
            Biquad lpRock = new Biquad(); lpRock.SetLowPass(320.0, 0.95);
            double ph = 0, m1 = 0, m2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                ph += 2.0 * Math.PI * (96.0 * Math.Exp(-t * 20.0) + 46.0) / SR;
                m1 += 2.0 * Math.PI * 485.0 / SR;
                m2 += 2.0 * Math.PI * 742.0 / SR;
                double nz = NextNoise(rng);
                double rock = Math.Sin(ph) * Math.Exp(-t * 16.0) * 0.92 + lpRock.Process(nz) * Math.Exp(-t * 18.0) * 1.35;
                double ring = (Math.Sin(m1) * 0.42 + Math.Sin(m2) * 0.28) * Math.Exp(-t * 14.5);
                buf[i] = rock + ring;
            }
            AddRoomReverb(buf, 0.20, 0.40);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_hurt_stone.wav"), buf, 0.86);
        }

        // 51. ENEMY HURT VOID: eerie low abyssal warble-shudder
        {
            int n = (int)(SR * 0.32);
            double[] buf = new double[n];
            Biquad bpVoid = new Biquad();
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Pow(Math.Min(1.0, t / 0.025), 0.7) * Math.Exp(-t * 7.2);
                double f0 = 96.0 - u * 34.0;
                ph1 += 2.0 * Math.PI * f0 / SR;
                ph2 += 2.0 * Math.PI * (f0 * 1.07) / SR;
                bpVoid.SetBandPass(560.0 - u * 290.0, 2.2);
                double tone = (Math.Sin(ph1) * 0.65 + Math.Sin(ph2) * 0.52) * (0.75 + 0.25 * Math.Sin(t * 48.0));
                buf[i] = (tone + bpVoid.Process(NextNoise(rng)) * 0.95) * env;
            }
            AddRoomReverb(buf, 0.26, 0.46);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_hurt_void.wav"), buf, 0.84);
        }

        // 52. ENEMY DEATH BONE: cascading pile of collapsing dry skeleton bones + mana chime
        {
            int n = (int)(SR * 0.62);
            double[] buf = new double[n];
            Biquad bpClack = new Biquad(); bpClack.SetBandPass(740.0, 3.2);
            double[] times = { 0.00, 0.048, 0.092, 0.145, 0.205, 0.270, 0.345, 0.420 };
            double[] freqs = { 540.0, 720.0, 440.0, 650.0, 510.0, 780.0, 470.0, 600.0 };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double nz = NextNoise(rng);
                double v = 0.0;
                for (int k = 0; k < times.Length; k++)
                {
                    double dt = t - times[k];
                    if (dt >= 0.0)
                    {
                        double amp = Math.Pow(0.84, k);
                        double dec = Math.Exp(-dt * (36.0 + k * 4.0));
                        v += (Math.Sin(2.0 * Math.PI * freqs[k] * dt) * 0.52 + Math.Sin(2.0 * Math.PI * freqs[k] * 1.54 * dt) * 0.26) * dec * amp;
                        v += bpClack.Process(nz) * Math.Exp(-dt * 48.0) * 0.72 * amp;
                    }
                }
                v += CrystalBell(t - 0.12, 880.0, 14.0) * 0.20;
                buf[i] = v;
            }
            AddRoomReverb(buf, 0.20, 0.40);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_death_bone.wav"), buf, 0.88);
        }

        // 53. ENEMY DEATH CHITIN: crunchy carapace collapse + fading spider hiss + mana chime
        {
            int n = (int)(SR * 0.52);
            double[] buf = new double[n];
            Biquad bpCrunch = new Biquad(); bpCrunch.SetBandPass(720.0, 2.0);
            Biquad bpHiss = new Biquad();
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double nz = NextNoise(rng);
                ph += 2.0 * Math.PI * (190.0 * Math.Exp(-t * 14.0) + 56.0) / SR;
                double pop = Math.Sin(ph) * Math.Exp(-t * 14.0) * 0.88;
                double pulse = Math.Exp(-t * 24.0) + 0.65 * Math.Exp(-Math.Pow((t - 0.065) * 32.0, 2.0)) + 0.45 * Math.Exp(-Math.Pow((t - 0.13) * 28.0, 2.0));
                double crunch = bpCrunch.Process(nz) * pulse * 1.25;
                bpHiss.SetBandPass(1280.0 - u * 520.0, 1.8);
                double hiss = bpHiss.Process(nz) * Math.Exp(-t * 6.8) * 0.72;
                double chime = CrystalBell(t - 0.08, 987.77, 15.0) * 0.22;
                buf[i] = pop + crunch + hiss + chime;
            }
            AddRoomReverb(buf, 0.18, 0.36);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_death_chitin.wav"), buf, 0.88);
        }

        // 54. ENEMY DEATH STONE: heavy crumbling boulder & crystal shatter collapse
        {
            int n = (int)(SR * 0.72);
            double[] buf = new double[n];
            Biquad lpRumble = new Biquad(); lpRumble.SetLowPass(220.0, 0.9);
            Biquad bpDebris = new Biquad(); bpDebris.SetBandPass(660.0, 1.5);
            double[] drops = { 0.00, 0.09, 0.17, 0.26, 0.36 };
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double nz = NextNoise(rng);
                ph += 2.0 * Math.PI * (82.0 * Math.Exp(-t * 6.5) + 34.0) / SR;
                double boom = Math.Sin(ph) * Math.Exp(-t * 5.2) * 1.05 + lpRumble.Process(nz) * Math.Exp(-t * 4.8) * 1.95;
                double rocks = 0.0;
                for (int k = 0; k < drops.Length; k++)
                {
                    double dt = t - drops[k];
                    if (dt >= 0.0)
                    {
                        rocks += bpDebris.Process(nz) * Math.Exp(-dt * 24.0) * (0.9 - k * 0.14);
                    }
                }
                double shard = CrystalBell(t - 0.04, 659.25, 10.0) * 0.24 + CrystalBell(t - 0.11, 880.0, 12.0) * 0.18;
                buf[i] = boom + rocks + shard;
            }
            AddRoomReverb(buf, 0.28, 0.50);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_death_stone.wav"), buf, 0.92);
        }

        // 55. ENEMY DEATH VOID: deep abyssal banishment whoosh & hollow echo
        {
            int n = (int)(SR * 0.68);
            double[] buf = new double[n];
            Biquad bpImplode = new Biquad();
            Biquad lpSub = new Biquad(); lpSub.SetLowPass(185.0, 1.0);
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Pow(Math.Min(1.0, t / 0.05), 0.7) * Math.Exp(-t * 3.8);
                double f0 = 128.0 * Math.Exp(-t * 4.8) + 34.0;
                ph1 += 2.0 * Math.PI * f0 / SR;
                ph2 += 2.0 * Math.PI * (f0 * 1.505) / SR;
                bpImplode.SetBandPass(740.0 * Math.Exp(-t * 3.5) + 180.0, 1.8);
                double nz = NextNoise(rng);
                double tone = (Math.Sin(ph1) * 0.85 + Math.Sin(ph2) * 0.40) * (0.80 + 0.20 * Math.Sin(t * 28.0));
                buf[i] = (tone + bpImplode.Process(nz) * 0.95 + lpSub.Process(nz) * 1.15) * env;
            }
            AddRoomReverb(buf, 0.34, 0.56);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_death_void.wav"), buf, 0.90);
        }

        // 56. ENEMY VOICE SKELETON: rattling bone-jaw clatter + hollow crypt rasp
        {
            int n = (int)(SR * 0.42);
            double[] buf = new double[n];
            Biquad bpRasp = new Biquad(); bpRasp.SetBandPass(580.0, 2.6);
            double[] clacks = { 0.02, 0.09, 0.155, 0.23 };
            double[] cFreqs = { 560.0, 640.0, 510.0, 600.0 };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double nz = NextNoise(rng);
                double jaw = 0.0;
                for (int k = 0; k < clacks.Length; k++)
                {
                    double dt = t - clacks[k];
                    if (dt >= 0.0)
                    {
                        jaw += Math.Sin(2.0 * Math.PI * cFreqs[k] * dt) * Math.Exp(-dt * 42.0) * 0.62;
                    }
                }
                double rasp = bpRasp.Process(nz) * Math.Sin(u * Math.PI) * 0.82;
                buf[i] = jaw + rasp;
            }
            AddRoomReverb(buf, 0.22, 0.44);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_voice_skeleton.wav"), buf, 0.80);
        }

        // 57. ENEMY VOICE SPIDER: menacing low mandible chitter clicks + dark hiss (non-shrill)
        {
            int n = (int)(SR * 0.42);
            double[] buf = new double[n];
            Biquad bpClick = new Biquad(); bpClick.SetBandPass(760.0, 3.6);
            Biquad bpHiss = new Biquad();
            double[] clicks = { 0.015, 0.068, 0.118, 0.175, 0.232 };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double nz = NextNoise(rng);
                double chitter = 0.0;
                for (int k = 0; k < clicks.Length; k++)
                {
                    double dt = t - clicks[k];
                    if (dt >= 0.0)
                    {
                        double cf = 560.0 + (k % 2) * 180.0;
                        chitter += (Math.Sin(2.0 * Math.PI * cf * dt) * 0.48 + bpClick.Process(nz) * 0.95) * Math.Exp(-dt * 62.0);
                    }
                }
                bpHiss.SetBandPass(1120.0 - u * 340.0, 1.8);
                double hiss = bpHiss.Process(nz) * Math.Sin(Math.Pow(u, 0.8) * Math.PI) * 0.78;
                buf[i] = chitter + hiss;
            }
            AddRoomReverb(buf, 0.16, 0.36);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_voice_spider.wav"), buf, 0.82);
        }

        // 58. ENEMY VOICE GOBLIN: mischievous Dungeon Defenders-style raspy goblin cackle (mid-register)
        {
            int n = (int)(SR * 0.48);
            double[] buf = new double[n];
            Biquad f1 = new Biquad();
            Biquad f2 = new Biquad();
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                // Three bouncy cackle syllables ("heh-heh-haa!")
                double syl1 = Math.Exp(-Math.Pow((t - 0.075) / 0.048, 2.0));
                double syl2 = Math.Exp(-Math.Pow((t - 0.195) / 0.052, 2.0));
                double syl3 = Math.Exp(-Math.Pow((t - 0.345) / 0.078, 2.0));
                double env = Math.Min(1.0, syl1 * 0.92 + syl2 * 1.0 + syl3 * 0.88);
                double f0 = (t < 0.14) ? (195.0 + t * 240.0) : ((t < 0.27) ? (220.0 + (t - 0.14) * 260.0) : (235.0 - (t - 0.27) * 180.0));
                ph += 2.0 * Math.PI * f0 / SR;
                double glottal = Math.Tanh(Math.Sin(ph) * 2.4 + Math.Sin(ph * 2.0) * 0.85) + NextNoise(rng) * 0.24;
                f1.SetBandPass(540.0, 3.0);
                f2.SetBandPass(1120.0, 3.4);
                buf[i] = (f1.Process(glottal) * 1.15 + f2.Process(glottal) * 0.78) * env;
            }
            AddRoomReverb(buf, 0.18, 0.38);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_voice_goblin.wav"), buf, 0.82);
        }

        // 59. ENEMY VOICE HOUND: deep guttural hellhound growl-snarl
        {
            int n = (int)(SR * 0.56);
            double[] buf = new double[n];
            Biquad f1 = new Biquad();
            Biquad f2 = new Biquad();
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Sin(Math.Pow(u, 0.65) * Math.PI);
                double f0 = 86.0 + Math.Sin(u * Math.PI) * 34.0 + Math.Sin(t * 95.0) * 7.5;
                ph += 2.0 * Math.PI * f0 / SR;
                double rattle = 0.72 + 0.28 * Math.Sin(2.0 * Math.PI * 32.0 * t);
                double glottal = Math.Tanh(Math.Sin(ph) * 2.6 + Math.Sin(ph * 2.0) * 0.90) * rattle + NextNoise(rng) * 0.45;
                f1.SetBandPass(310.0 + Math.Sin(u * Math.PI) * 140.0, 2.6);
                f2.SetBandPass(760.0 + Math.Sin(u * Math.PI) * 240.0, 3.0);
                buf[i] = (f1.Process(glottal) * 1.25 + f2.Process(glottal) * 0.82) * env;
            }
            AddRoomReverb(buf, 0.20, 0.40);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_voice_hound.wav"), buf, 0.86);
        }

        // 60. ENEMY VOICE CULTIST: somber dark ritual chant-whisper pulse
        {
            int n = (int)(SR * 0.62);
            double[] buf = new double[n];
            Biquad f1 = new Biquad();
            Biquad f2 = new Biquad();
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Sin(Math.Pow(u, 0.75) * Math.PI);
                double f0 = (t < 0.30) ? 118.0 : 104.0;
                ph1 += 2.0 * Math.PI * f0 / SR;
                ph2 += 2.0 * Math.PI * (f0 * 1.498) / SR;
                double src = Math.Tanh(Math.Sin(ph1) * 1.8 + Math.Sin(ph2) * 0.65) + NextNoise(rng) * 0.36;
                f1.SetBandPass(380.0 - u * 70.0, 3.8);
                f2.SetBandPass(820.0 - u * 160.0, 4.0);
                buf[i] = (f1.Process(src) * 1.15 + f2.Process(src) * 0.65) * env;
            }
            AddRoomReverb(buf, 0.32, 0.54);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_voice_cultist.wav"), buf, 0.82);
        }

        // 61. ENEMY VOICE BRUTE: deep ogre/golem territorial grunt-bellow
        {
            int n = (int)(SR * 0.58);
            double[] buf = new double[n];
            Biquad f1 = new Biquad();
            Biquad f2 = new Biquad();
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Pow(Math.Min(1.0, t / 0.07), 0.75) * Math.Exp(-Math.Max(0.0, t - 0.22) * 4.2);
                double f0 = 66.0 + Math.Sin(u * Math.PI) * 16.0 - u * 14.0;
                ph += 2.0 * Math.PI * f0 / SR;
                double glottal = Math.Tanh(Math.Sin(ph) * 2.5 + Math.Sin(ph * 2.0) * 0.80) + NextNoise(rng) * 0.38;
                f1.SetBandPass(260.0 + Math.Sin(u * Math.PI) * 110.0, 2.8);
                f2.SetBandPass(640.0 + Math.Sin(u * Math.PI) * 180.0, 3.2);
                buf[i] = (f1.Process(glottal) * 1.35 + f2.Process(glottal) * 0.72) * env;
            }
            AddRoomReverb(buf, 0.26, 0.48);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_voice_brute.wav"), buf, 0.88);
        }

        // 62. ENEMY VOICE VOID: haunting deep abyssal whisper-murmur
        {
            int n = (int)(SR * 0.64);
            double[] buf = new double[n];
            Biquad bpWhisper = new Biquad();
            double ph1 = 0, ph2 = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double u = (double)i / n;
                double env = Math.Sin(u * Math.PI);
                ph1 += 2.0 * Math.PI * (68.0 - u * 14.0) / SR;
                ph2 += 2.0 * Math.PI * (102.0 + Math.Sin(t * 11.0) * 6.0) / SR;
                bpWhisper.SetBandPass(460.0 + Math.Sin(u * Math.PI) * 260.0, 2.4);
                double drone = (Math.Sin(ph1) * 0.68 + Math.Sin(ph2) * 0.38) * (0.76 + 0.24 * Math.Sin(t * 18.0));
                buf[i] = (drone + bpWhisper.Process(NextNoise(rng)) * 0.92) * env;
            }
            AddRoomReverb(buf, 0.36, 0.58);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_voice_void.wav"), buf, 0.84);
        }

        // 63. ENEMY STEP HEAVY: deep booming ogre/golem/boss footstep thud
        {
            int n = (int)(SR * 0.28);
            double[] buf = new double[n];
            Biquad lpSub = new Biquad(); lpSub.SetLowPass(170.0, 0.95);
            Biquad bpGrit = new Biquad(); bpGrit.SetBandPass(520.0, 1.6);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                ph += 2.0 * Math.PI * (74.0 * Math.Exp(-t * 22.0) + 32.0) / SR;
                double nz = NextNoise(rng);
                buf[i] = Math.Sin(ph) * Math.Exp(-t * 16.0) * 1.15
                       + lpSub.Process(nz) * Math.Exp(-t * 14.0) * 1.95
                       + bpGrit.Process(nz) * Math.Exp(-t * 32.0) * 0.52;
            }
            AddRoomReverb(buf, 0.22, 0.44);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_step_heavy.wav"), buf, 0.88);
        }

        // 64. ENEMY STEP CHITIN: quick subtle 3-tap spider leg scuttle on stone
        {
            int n = (int)(SR * 0.16);
            double[] buf = new double[n];
            Biquad bpTick = new Biquad(); bpTick.SetBandPass(880.0, 3.2);
            double[] taps = { 0.005, 0.045, 0.088 };
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double nz = NextNoise(rng);
                double v = 0.0;
                for (int k = 0; k < taps.Length; k++)
                {
                    double dt = t - taps[k];
                    if (dt >= 0.0)
                    {
                        double f = 620.0 + k * 90.0;
                        v += (Math.Sin(2.0 * Math.PI * f * dt) * 0.45 + bpTick.Process(nz) * 0.85) * Math.Exp(-dt * 72.0) * (1.0 - k * 0.12);
                    }
                }
                buf[i] = v;
            }
            NormalizeAndWrite(Path.Combine(outDir, "enemy_step_chitin.wav"), buf, 0.72);
        }

        // 65. ENEMY BITE SNAP: sharp monster jaws/mandibles snapping shut
        {
            int n = (int)(SR * 0.20);
            double[] buf = new double[n];
            Biquad bpSnap = new Biquad(); bpSnap.SetBandPass(920.0, 2.2);
            Biquad lpJaw = new Biquad(); lpJaw.SetLowPass(340.0, 1.0);
            double ph = 0;
            for (int i = 0; i < n; i++)
            {
                double t = (double)i / SR;
                double nz = NextNoise(rng);
                ph += 2.0 * Math.PI * (290.0 * Math.Exp(-t * 36.0) + 92.0) / SR;
                double jaw = Math.Sin(ph) * Math.Exp(-t * 28.0) * 0.95 + lpJaw.Process(nz) * Math.Exp(-t * 26.0) * 1.15;
                double snap = bpSnap.Process(nz) * Math.Exp(-t * 48.0) * 1.35;
                buf[i] = jaw + snap;
            }
            AddRoomReverb(buf, 0.12, 0.30);
            NormalizeAndWrite(Path.Combine(outDir, "enemy_bite_snap.wav"), buf, 0.88);
        }
    }
}
"@

Add-Type -TypeDefinition $dspCode
Write-Host "Synthesizing all 72 Dungeon Defenders-style 44.1kHz SFX WAVs into $OutDir ..."
[RealisticSfxSynth]::GenerateAll((Resolve-Path $OutDir).Path)
Write-Host "Done!"
