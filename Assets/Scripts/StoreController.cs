using System;
using System.Collections.Generic;
using System.Threading.Tasks;
using UnityEngine;
using UnityEngine.Purchasing;

namespace DreamEscape
{
    public class StoreController : MonoBehaviour
    {
        public static StoreController Instance { get; private set; }

        private PurchasingController controller;
        private string storeName;
        private string pendingId;
        private Action<bool> pendingCallback;
        private readonly Dictionary<string, string> prices = new Dictionary<string, string>();

        private void Awake()
        {
            if (Instance != null && Instance != this)
            {
                Destroy(gameObject);
                return;
            }
            Instance = this;
            DontDestroyOnLoad(gameObject);
        }

        private void Start()
        {
            if (Application.isEditor) return;
            InitializeIap();
        }

        private async void InitializeIap()
        {
            try
            {
                storeName = UnityIAPServices.GetDefaultStore();
                controller = new PurchasingController(storeName);
                controller.OnProductsFetched += OnProductsFetched;
                controller.OnProductsFetchFailed += OnProductsFetchFailed;
                controller.OnPurchasePending += OnPurchasePending;
                controller.OnPurchaseFailed += OnPurchaseFailed;
                controller.OnPurchaseConfirmed += OnPurchaseConfirmed;
                controller.OnStoreDisconnected += OnStoreDisconnected;
                await controller.Connect();

                CatalogProvider catalog = new CatalogProvider();
                for (int i = 0; i < Products.Gems.Count; i++)
                    catalog.AddProduct(Products.Gems[i].Id, ProductType.Consumable);
                for (int i = 0; i < Products.Features.Count; i++)
                    catalog.AddProduct(Products.Features[i].Id, ProductType.NonConsumable);
                catalog.FetchProducts(delegate (List<ProductDefinition> defs)
                {
                    controller.FetchProductsWithNoRetries(defs, storeName);
                }, storeName);
            }
            catch (Exception e)
            {
                Debug.LogWarning("IAP initialization failed: " + e.Message);
            }
        }

        private void OnProductsFetched(string name, List<Product> products)
        {
            for (int i = 0; i < products.Count; i++)
            {
                Product p = products[i];
                string id = p.definition != null ? p.definition.id : "";
                string price = p.metadata != null ? p.metadata.localizedPriceString : "";
                if (!string.IsNullOrEmpty(price)) prices[id] = price;
            }
        }

        private void OnProductsFetchFailed(string name, ProductFetchFailed failure)
        {
            Debug.LogWarning("IAP product fetch failed on " + name);
        }

        private void OnPurchasePending(string name, PendingOrder order)
        {
            if (!string.IsNullOrEmpty(pendingId)) Grant(pendingId);
            if (pendingCallback != null) pendingCallback(true);
            pendingId = null;
            pendingCallback = null;
            controller.ConfirmPurchase(order);
        }

        private void OnPurchaseFailed(string name, FailedOrder order)
        {
            pendingId = null;
            if (pendingCallback != null) pendingCallback(false);
            pendingCallback = null;
            Debug.LogWarning("IAP purchase failed on " + name);
        }

        private void OnPurchaseConfirmed(string name, Order order)
        {
            Debug.Log("IAP purchase confirmed: " + name);
        }

        private void OnStoreDisconnected(string name, StoreConnectionFailureDescription description)
        {
            Debug.LogWarning("IAP store disconnected: " + name);
        }

        private static void Grant(string id)
        {
            for (int i = 0; i < Products.Gems.Count; i++)
            {
                if (Products.Gems[i].Id == id)
                {
                    SaveManager.Data.AddGems(Products.Gems[i].Gems);
                    return;
                }
            }
            for (int i = 0; i < Products.Features.Count; i++)
            {
                if (Products.Features[i].Id == id)
                {
                    SaveManager.Data.Grant(id);
                    return;
                }
            }
        }

        public string PriceFor(string id, string fallback)
        {
            string price;
            return prices.TryGetValue(id, out price) && !string.IsNullOrEmpty(price) ? price : fallback;
        }

        public void Buy(string id, Action<bool> callback)
        {
            if (SaveManager.Data.demoPayments)
            {
                Grant(id);
                if (callback != null) callback(true);
                return;
            }
            pendingId = id;
            pendingCallback = callback;
            if (controller == null || string.IsNullOrEmpty(storeName))
            {
                if (pendingCallback != null) pendingCallback(false);
                pendingCallback = null;
                pendingId = null;
                return;
            }
            controller.PurchaseProduct(id, storeName);
        }

        private void OnDestroy()
        {
            if (controller == null) return;
            controller.OnProductsFetched -= OnProductsFetched;
            controller.OnProductsFetchFailed -= OnProductsFetchFailed;
            controller.OnPurchasePending -= OnPurchasePending;
            controller.OnPurchaseFailed -= OnPurchaseFailed;
            controller.OnPurchaseConfirmed -= OnPurchaseConfirmed;
            controller.OnStoreDisconnected -= OnStoreDisconnected;
        }
    }
}
