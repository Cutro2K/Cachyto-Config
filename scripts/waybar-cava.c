/*
 * waybar-cava.c - Lightweight real-time PipeWire/PulseAudio FFT spectrum visualizer for Waybar
 * Compiles with: gcc -O3 waybar-cava.c -o ~/.local/bin/waybar-cava $(pkg-config --cflags --libs libpulse-simple) -lm
 */
#include <math.h>
#include <pulse/error.h>
#include <pulse/simple.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define SAMPLE_RATE 44100
#define FFT_SIZE 1024
#define NUM_BARS 16

static const char *BAR_CHARS[8] = {"▁", "▂", "▃", "▄", "▅", "▆", "▇", "█"};

static void fft_radix2(float *re, float *im, int n) {
    for (int i = 1, j = 0; i < n; i++) {
        int bit = n >> 1;
        for (; j & bit; bit >>= 1) j ^= bit;
        j ^= bit;
        if (i < j) {
            float tr = re[i]; re[i] = re[j]; re[j] = tr;
            float ti = im[i]; im[i] = im[j]; im[j] = ti;
        }
    }
    for (int len = 2; len <= n; len <<= 1) {
        float ang = -2.0f * (float)M_PI / (float)len;
        float wlen_r = cosf(ang), wlen_i = sinf(ang);
        for (int i = 0; i < n; i += len) {
            float wr = 1.0f, wi = 0.0f;
            for (int j = 0; j < len / 2; j++) {
                float u_r = re[i + j], u_i = im[i + j];
                float v_r = re[i + j + len / 2] * wr - im[i + j + len / 2] * wi;
                float v_i = re[i + j + len / 2] * wi + im[i + j + len / 2] * wr;
                re[i + j] = u_r + v_r;
                im[i + j] = u_i + v_i;
                re[i + j + len / 2] = u_r - v_r;
                im[i + j + len / 2] = u_i - v_i;
                float nwr = wr * wlen_r - wi * wlen_i;
                wi = wr * wlen_i + wi * wlen_r;
                wr = nwr;
            }
        }
    }
}

int main(void) {
    static const pa_sample_spec ss = {
        .format = PA_SAMPLE_S16LE,
        .rate = SAMPLE_RATE,
        .channels = 1
    };
    static const pa_buffer_attr ba = {
        .maxlength = (uint32_t)-1,
        .fragsize = FFT_SIZE * sizeof(int16_t)
    };

    float window[FFT_SIZE];
    for (int i = 0; i < FFT_SIZE; i++) {
        window[i] = 0.5f * (1.0f - cosf(2.0f * (float)M_PI * (float)i / (float)(FFT_SIZE - 1)));
    }

    int bin_start[NUM_BARS], bin_end[NUM_BARS];
    float min_freq = 50.0f, max_freq = 11000.0f;
    for (int b = 0; b < NUM_BARS; b++) {
        float f0 = min_freq * powf(max_freq / min_freq, (float)b / (float)NUM_BARS);
        float f1 = min_freq * powf(max_freq / min_freq, (float)(b + 1) / (float)NUM_BARS);
        int k0 = (int)(f0 * FFT_SIZE / SAMPLE_RATE);
        int k1 = (int)(f1 * FFT_SIZE / SAMPLE_RATE);
        if (k0 < 1) k0 = 1;
        if (k1 <= k0) k1 = k0 + 1;
        if (k1 > FFT_SIZE / 2) k1 = FFT_SIZE / 2;
        bin_start[b] = k0;
        bin_end[b] = k1;
    }

    float smooth_bars[NUM_BARS] = {0};
    float agc_peak = 0.08f;

    while (1) {
        int error = 0;
        pa_simple *s = pa_simple_new(NULL, "waybar-cava", PA_STREAM_RECORD, "@DEFAULT_MONITOR@",
                                     "spectrum", &ss, NULL, &ba, &error);
        if (!s) {
            printf("{\"text\": \"▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁\", \"class\": \"silent\"}\n");
            fflush(stdout);
            sleep(2);
            continue;
        }

        int16_t pcm[FFT_SIZE];
        float re[FFT_SIZE], im[FFT_SIZE];

        while (pa_simple_read(s, pcm, sizeof(pcm), &error) >= 0) {
            float rms = 0.0f;
            for (int i = 0; i < FFT_SIZE; i++) {
                float sample = (float)pcm[i] / 32768.0f;
                rms += sample * sample;
                re[i] = sample * window[i];
                im[i] = 0.0f;
            }
            rms = sqrtf(rms / (float)FFT_SIZE);

            if (rms < 0.0005f) {
                int any_active = 0;
                for (int b = 0; b < NUM_BARS; b++) {
                    smooth_bars[b] *= 0.72f;
                    if (smooth_bars[b] > 0.05f) any_active = 1;
                }
                if (!any_active) {
                    printf("{\"text\": \"▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁\", \"class\": \"silent\"}\n");
                    fflush(stdout);
                    continue;
                }
            } else {
                fft_radix2(re, im, FFT_SIZE);
            }

            float frame_max = 0.02f;
            for (int b = 0; b < NUM_BARS; b++) {
                float sum = 0.0f;
                int count = bin_end[b] - bin_start[b];
                for (int k = bin_start[b]; k < bin_end[b]; k++) {
                    sum += sqrtf(re[k] * re[k] + im[k] * im[k]);
                }
                float val = (count > 0) ? (sum / (float)count) : 0.0f;
                /* Frequency tilt so mids and highs are balanced with bass */
                val *= (0.7f + 0.18f * (float)b);
                if (val > frame_max) frame_max = val;

                float norm = val / agc_peak;
                if (norm > 1.0f) norm = 1.0f;
                norm = powf(norm, 0.75f);

                if (norm > smooth_bars[b]) {
                    smooth_bars[b] = smooth_bars[b] * 0.35f + norm * 0.65f;
                } else {
                    smooth_bars[b] = smooth_bars[b] * 0.78f + norm * 0.22f;
                }
            }

            if (frame_max > agc_peak) {
                agc_peak = agc_peak * 0.85f + frame_max * 0.15f;
            } else {
                agc_peak = agc_peak * 0.995f + frame_max * 0.005f;
                if (agc_peak < 0.04f) agc_peak = 0.04f;
            }

            char out[128] = {0};
            for (int b = 0; b < NUM_BARS; b++) {
                int idx = (int)(smooth_bars[b] * 7.99f);
                if (idx < 0) idx = 0;
                if (idx > 7) idx = 7;
                strcat(out, BAR_CHARS[idx]);
            }

            printf("{\"text\": \"%s\", \"class\": \"%s\"}\n",
                   out, (rms >= 0.0005f) ? "playing" : "silent");
            fflush(stdout);
        }

        pa_simple_free(s);
        sleep(1);
    }
    return 0;
}
