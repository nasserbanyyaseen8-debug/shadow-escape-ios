using System.Collections;
using System.Collections.Generic;
using UnityEngine;

namespace RootedEchoes.Core
{
    /// <summary>
    /// Original-audio mixer. A dedicated menu loop and five chapter loops
    /// crossfade between screens; a separate long ambience loop and one-shot
    /// puzzle feedback respect the SFX slider and mute flag.
    /// </summary>
    public sealed class AudioController : MonoBehaviour
    {
        public static AudioController Instance { get; private set; }

        private AudioSource music;
        private AudioSource musicNext;
        private AudioSource ambience;
        private AudioSource oneShot;
        private readonly Dictionary<string, AudioClip> clips = new Dictionary<string, AudioClip>();
        private SettingsData settings;
        private string currentMusic;
        private Coroutine musicFade;
        private float musicBaseVolume = 0.55f * 0.55f;

        public static AudioController Create(GameObject host)
        {
            if (Instance != null) return Instance;
            Instance = host.AddComponent<AudioController>();
            return Instance;
        }

        private void Awake()
        {
            if (Instance != null && Instance != this)
            {
                Destroy(gameObject);
                return;
            }

            Instance = this;
            music = gameObject.AddComponent<AudioSource>();
            musicNext = gameObject.AddComponent<AudioSource>();
            ambience = gameObject.AddComponent<AudioSource>();
            oneShot = gameObject.AddComponent<AudioSource>();

            ConfigureSources();
            CacheClips();
            StartLoops();
        }

        private void ConfigureSources()
        {
            ConfigureLoop(music);
            ConfigureLoop(musicNext);
            musicNext.volume = 0f;

            ConfigureLoop(ambience);
            ambience.pitch = 0.82f;

            oneShot.playOnAwake = false;
            oneShot.loop = false;
            oneShot.spatialBlend = 0f;
        }

        private static void ConfigureLoop(AudioSource source)
        {
            source.playOnAwake = false;
            source.loop = true;
            source.spatialBlend = 0f;
        }

        private void CacheClips()
        {
            string[] names =
            {
                "music_menu", "music_chapter1", "music_chapter2", "music_chapter3",
                "music_chapter4", "music_chapter5", "ambient",
                "tap", "step", "success", "fail", "hint", "pickup", "door", "combine"
            };
            foreach (string name in names)
            {
                AudioClip clip = Resources.Load<AudioClip>("Audio/" + name);
                if (clip != null) clips[name] = clip;
            }
        }

        private void StartLoops()
        {
            if (clips.TryGetValue("ambient", out AudioClip air))
            {
                ambience.clip = air;
                if (!ambience.isPlaying) ambience.Play();
            }

            PlayMusic("music_menu");
        }

        /// <summary>Menu loop; used on the splash, main menu and chapter select.</summary>
        public void SetMusicMenu()
        {
            PlayMusic("music_menu");
        }

        /// <summary>Chapter-specific loop; used while solving that chapter's stages.</summary>
        public void SetMusicChapter(int chapter)
        {
            PlayMusic("music_chapter" + (Mathf.Clamp(chapter, 0, GameConstants.ChapterCount - 1) + 1));
        }

        private void PlayMusic(string name)
        {
            if (!clips.ContainsKey(name)) return;
            if (currentMusic == name && music != null && music.isPlaying) return;

            if (musicFade != null)
            {
                StopCoroutine(musicFade);
                musicFade = null;
            }
            if (musicNext != null)
            {
                musicNext.Stop();
                musicNext.volume = 0f;
            }
            if (music != null) music.volume = musicBaseVolume;

            bool firstTrack = currentMusic == null;
            musicNext.clip = clips[name];
            musicNext.volume = firstTrack ? musicBaseVolume : 0f;
            if (!musicNext.isPlaying) musicNext.Play();
            currentMusic = name;

            if (firstTrack || music == null || !music.isPlaying || music.clip == null)
            {
                // First start: swap immediately so the loop is already on the
                // main source when settings are applied.
                AudioSource old = music;
                music = musicNext;
                musicNext = old;
                musicNext.Stop();
                musicNext.volume = 0f;
                return;
            }

            musicFade = StartCoroutine(CrossfadeMusic());
        }

        private IEnumerator CrossfadeMusic()
        {
            const float duration = 1.6f;
            float elapsed = 0f;
            while (elapsed < duration)
            {
                float t = Mathf.Clamp01(elapsed / duration);
                float smooth = t * t * (3f - 2f * t);
                music.volume = musicBaseVolume * (1f - smooth);
                musicNext.volume = musicBaseVolume * smooth;
                elapsed += Time.unscaledDeltaTime;
                yield return null;
            }

            AudioSource old = music;
            music = musicNext;
            musicNext = old;
            music.volume = musicBaseVolume;
            musicNext.Stop();
            musicNext.volume = 0f;
            musicFade = null;
        }

        public void ApplySettings(SettingsData data)
        {
            settings = data;
            float master = settings != null && settings.muted ? 0f : 1f;

            musicBaseVolume = (settings == null ? 0.55f : settings.music) * 0.55f * master;
            float ambienceVolume = (settings == null ? 0.45f : settings.ambience) * 0.50f * master;
            float sfxVolume = (settings == null ? 0.80f : settings.sfx) * master;

            music.volume = musicBaseVolume;
            musicNext.volume = 0f;
            ambience.volume = ambienceVolume;
            oneShot.volume = sfxVolume;

            if (!music.isPlaying && music.clip != null) music.Play();
            if (!ambience.isPlaying && ambience.clip != null) ambience.Play();
        }

        public void ToggleMute()
        {
            if (settings == null) settings = SaveManager.Profile.settings;
            settings.muted = !settings.muted;
            SaveManager.Save();
            ApplySettings(settings);
            if (!settings.muted) PlaySfx("tap");
        }

        public void PlaySfx(string name)
        {
            if (settings != null && settings.muted) return;
            if (clips.TryGetValue(name, out AudioClip clip))
                oneShot.PlayOneShot(clip, 1f);
            else if (clips.TryGetValue("tap", out AudioClip fallback))
                oneShot.PlayOneShot(fallback, 0.6f);
        }

        /// <summary>Light tactile feedback placeholder; iOS silently ignores unsupported vibration APIs.</summary>
        public void Tactile(string sfxName = "tap")
        {
            PlaySfx(sfxName);
            try { Handheld.Vibrate(); }
            catch (System.Exception) { /* Not supported on iOS: audio feedback still fires. */ }
        }
    }
}
