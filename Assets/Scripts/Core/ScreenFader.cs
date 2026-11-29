using System;
using System.Collections;
using UnityEngine;

namespace RootedEchoes.Core
{
    /// <summary>Full-screen, unscaled fade used for menu, chapter and overlay transitions.</summary>
    [RequireComponent(typeof(CanvasGroup))]
    public sealed class ScreenFader : MonoBehaviour
    {
        private CanvasGroup group;
        private bool busy;
        private Action queuedTransition;

        private void Awake()
        {
            group = GetComponent<CanvasGroup>();
            group.alpha = 1f;
            group.blocksRaycasts = true;
        }

        public void CoverImmediately()
        {
            group.alpha = 1f;
            group.blocksRaycasts = true;
        }

        /// <summary>Hard reset used by the splash failsafe if a fade ever stalls.</summary>
        public void ShowImmediately()
        {
            StopAllCoroutines();
            busy = false;
            queuedTransition = null;
            group.alpha = 0f;
            group.blocksRaycasts = false;
        }

        /// <summary>Queue the latest request if a fade is already running.</summary>
        public void Transition(Action midpoint)
        {
            if (busy)
            {
                queuedTransition = midpoint;
                return;
            }
            StartCoroutine(TransitionRoutine(midpoint));
        }

        public void FadeIn(float duration = 0.45f)
        {
            if (busy) return;
            busy = true;
            StartCoroutine(FadeRoutine(1f, 0f, duration, ReleaseBusy));
        }

        private IEnumerator TransitionRoutine(Action midpoint)
        {
            busy = true;
            yield return FadeRoutine(group.alpha, 1f, 0.28f, null);
            midpoint?.Invoke();
            yield return FadeRoutine(1f, 0f, 0.42f, null);
            ReleaseBusy();
        }

        private void ReleaseBusy()
        {
            busy = false;
            Action next = queuedTransition;
            queuedTransition = null;
            if (next != null) StartCoroutine(TransitionRoutine(next));
        }

        private IEnumerator FadeRoutine(float from, float to, float duration, Action done)
        {
            float elapsed = 0f;
            while (elapsed < duration)
            {
                elapsed += Time.unscaledDeltaTime;
                group.alpha = Mathf.Lerp(from, to, Mathf.Clamp01(elapsed / duration));
                yield return null;
            }

            group.alpha = to;
            group.blocksRaycasts = to > 0.01f;
            done?.Invoke();
        }
    }
}
