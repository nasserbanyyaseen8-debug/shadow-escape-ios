using System.Collections.Generic;
using UnityEngine;

namespace DreamEscape
{
    public class AudioController : MonoBehaviour
    {
        private static AudioController instance;
        private readonly Dictionary<string, AudioClip> clips = new Dictionary<string, AudioClip>();
        private readonly Dictionary<string, AudioSource> sources = new Dictionary<string, AudioSource>();
        private AudioSource music;

        private static readonly string[] Names =
        {
            "ambient", "tap", "pickup", "combine", "door", "hint", "success", "fail", "step"
        };

        public static AudioController Instance { get { return instance; } }

        private void Awake()
        {
            if (instance != null && instance != this)
            {
                Destroy(gameObject);
                return;
            }
            instance = this;
            DontDestroyOnLoad(gameObject);

            for (int i = 0; i < Names.Length; i++)
            {
                AudioClip clip = Resources.Load<AudioClip>("Audio/" + Names[i]);
                if (clip == null)
                {
                    Debug.LogWarning("Missing audio: " + Names[i]);
                    continue;
                }
                clips[Names[i]] = clip;
                AudioSource source = gameObject.AddComponent<AudioSource>();
                source.playOnAwake = false;
                source.clip = clip;
                source.volume = Names[i] == "ambient" ? 0.15f : 0.75f;
                source.loop = Names[i] == "ambient";
                sources[Names[i]] = source;
                if (Names[i] == "ambient") music = source;
            }
            Apply();
        }

        public static void Play(string name)
        {
            if (instance == null) return;
            if (!instance.sources.ContainsKey(name)) return;
            if (name != "ambient" && !SaveManager.Data.sfx) return;
            AudioSource source = instance.sources[name];
            if (name != "ambient")
            {
                source.Stop();
                source.Play();
            }
        }

        public static void Apply()
        {
            if (instance == null || instance.music == null) return;
            if (SaveManager.Data.music && !instance.music.isPlaying) instance.music.Play();
            if (!SaveManager.Data.music) instance.music.Stop();
        }
    }
}
