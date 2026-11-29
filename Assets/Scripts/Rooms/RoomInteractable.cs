using System;
using UnityEngine;
using UnityEngine.EventSystems;

namespace RootedEchoes.Rooms
{
    /// <summary>
    /// Makes a real 3D object clickable through the uGUI EventSystem.
    /// The scene camera carries a PhysicsRaycaster, so pointer events reach
    /// any mesh with a Collider that has this component.
    /// </summary>
    public sealed class RoomInteractable : MonoBehaviour, IPointerClickHandler
    {
        public string id;
        public Action<string> onClick;

        public void OnPointerClick(PointerEventData eventData)
        {
            if (!string.IsNullOrEmpty(id) && onClick != null) onClick(id);
        }
    }
}
