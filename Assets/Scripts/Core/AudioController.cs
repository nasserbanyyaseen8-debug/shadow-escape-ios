using System.Collections.Generic;
using UnityEngine;

namespace RootedEchoes.Core
{
    /// <summary>
    /// Tiny original-audio mixer. Music and ambience loop at separate volumes;
    /// UI/puzzle feedback is one-shot and respects the SFX slider and mute flag.
    /// </summary>
    public sealed class AudioController : MonoBehaviour
    {
        public static AudioController Instance { get; private set; }

        private AudioSource music;
        private AudioSource ambience;
        private AudioSource oneShot;
        private readonly Dictionary<string, AudioClip> clips = new Dictionary<string, AudioClip>();
        private SettingsData settings;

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
            ambience = gameObject.AddComponent<AudioSource>();
            oneShot = gameObject.AddComponent<AudioSource>();

            ConfigureSources();
            CacheClips();
            StartLoops();
        }

        private void ConfigureSources()
        {
            music.playOnAwake = false;
            music.loop = true;
            music.spatialBlend = 0f;

            ambience.playOnAwake = false;
            ambience.loop = true;
            ambience.spatialBlend = 0f;
            ambience.pitch = 0.82f;

            oneShot.playOnAwake = false;
            oneShot.loop = false;
            oneShot.spatialBlend = 0f;
        }

        private void CacheClips()
        {
            string[] names = { "ambient", "tap", "step", "success", "fail", "hint", "pickup", "door", "combine" };
            foreach (string name in names)
            {
                AudioClip clip = Resources.Load<AudioClip>("Audio/" + name);
                if (clip != null) clips[name] = clip;
            }
        }

        private void StartLoops()
        {
            if (clips.TryGetValue("ambient", out AudioClip clip))
            {
                music.clip = clip;
                ambience.clip = clip;
                if (!music.isPlaying) music.Play();
                if (!ambience.isPlaying) ambience.Play();
            }
        }

        public void ApplySettings(SettingsData data)
        {
            settings = data;
            float master = settings != null && settings.muted ? 0f : 1f;

            music.volume = (settings == null ? 0.55f : settings.music) * 0.55f * master;
            ambience.volume = (settings == null ? 0.45f : settings.ambience) * 0.50f * master;
            oneShot.volume = (settings == null ? 0.80f : settings.sfx) * master;

            if (settings != null && settings.muted)
            {
                music.Pause();
                ambience.Pause();
            }
            else
            {
                if (!music.isPlaying && music.clip != null) music.Play();
                if (!ambience.isPlaying && ambience.clip != null) ambience.Play();
            }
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

        /// <summary>Light tactile feedback placeholder; iOSsilently ignores unsupported vibration APIs.</summary>
        public void Tactile(string sfxName = "tap")
        {
            PlaySfx(sfxName);
            try { Handheld.Vibrate(); }
            catch (System.Exception) { /* Not supported on iOS: audio feedback still fires. */ }
        }
    }
}
