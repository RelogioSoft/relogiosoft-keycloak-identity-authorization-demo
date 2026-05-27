import { useEffect, useState } from "react";

const appConfig = {
  oidc: {
    authority: import.meta.env.VITE_OIDC_AUTHORITY || "",
    issuer: import.meta.env.VITE_OIDC_ISSUER || "",
    clientId: import.meta.env.VITE_OIDC_CLIENT_ID || "",
    redirectUri: import.meta.env.VITE_OIDC_REDIRECT_URI || "",
    postLogoutRedirectUri: import.meta.env.VITE_OIDC_POST_LOGOUT_REDIRECT_URI || "",
    scope: import.meta.env.VITE_OIDC_SCOPE || "openid orders:read orders:write"
  },
  apiBaseUrl: import.meta.env.VITE_API_BASE_URL || ""
};

const missingConfig = [
  ["VITE_OIDC_AUTHORITY", appConfig.oidc.authority],
  ["VITE_OIDC_ISSUER", appConfig.oidc.issuer],
  ["VITE_OIDC_CLIENT_ID", appConfig.oidc.clientId],
  ["VITE_OIDC_REDIRECT_URI", appConfig.oidc.redirectUri],
  ["VITE_OIDC_POST_LOGOUT_REDIRECT_URI", appConfig.oidc.postLogoutRedirectUri],
  ["VITE_API_BASE_URL", appConfig.apiBaseUrl]
].filter(([, value]) => !value);

const pkceStorageKey = "demo-pkce";
let lastHandledAuthorizationCode = null;

function randomString(length = 64) {
  const chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~";
  const values = crypto.getRandomValues(new Uint8Array(length));
  return Array.from(values, (value) => chars[value % chars.length]).join("");
}

async function sha256Base64Url(value) {
  const bytes = new TextEncoder().encode(value);
  const hash = await crypto.subtle.digest("SHA-256", bytes);
  const hashBytes = Array.from(new Uint8Array(hash), (item) => String.fromCharCode(item)).join("");
  return btoa(hashBytes).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/g, "");
}

function decodeJwt(token) {
  if (!token) {
    return null;
  }

  const [, payload] = token.split(".");
  if (!payload) {
    return null;
  }

  const normalized = payload.replace(/-/g, "+").replace(/_/g, "/");
  const padded = normalized + "=".repeat((4 - (normalized.length % 4 || 4)) % 4);
  return JSON.parse(atob(padded));
}

function tokenIsExpired(expiresAt) {
  if (!expiresAt) {
    return true;
  }

  const now = Math.floor(Date.now() / 1000);
  return now >= expiresAt - 15;
}

function mergeClaims(primaryClaims, fallbackClaims) {
  if (!primaryClaims && !fallbackClaims) {
    return null;
  }

  return {
    ...(primaryClaims ?? {}),
    ...(fallbackClaims ?? {})
  };
}

export default function App() {
  const configured = missingConfig.length === 0;
  const [tokens, setTokens] = useState(null);
  const [authStatus, setAuthStatus] = useState(
    configured
      ? "Not logged in."
      : `Missing frontend configuration: ${missingConfig.map(([name]) => name).join(", ")}`
  );
  const [apiResults, setApiResults] = useState([]);
  const [busy, setBusy] = useState(false);
  const accessTokenClaims = mergeClaims(decodeJwt(tokens?.accessToken), tokens?.userInfoClaims);
  const idTokenClaims = decodeJwt(tokens?.idToken);
  const refreshTokenClaims = decodeJwt(tokens?.refreshToken);

  useEffect(() => {
    async function handleCallback() {
      const url = new URL(window.location.href);
      const code = url.searchParams.get("code");
      const state = url.searchParams.get("state");

      if (!configured) {
        return;
      }

      if (!code) {
        return;
      }

      if (code === lastHandledAuthorizationCode) {
        return;
      }

      const pkce = sessionStorage.getItem(pkceStorageKey);
      if (!pkce) {
        setAuthStatus("Missing PKCE state. Start login again.");
        return;
      }

      const { verifier, state: expectedState, nonce: expectedNonce } = JSON.parse(pkce);
      if (state !== expectedState) {
        setAuthStatus("Invalid OIDC state.");
        return;
      }

      // React StrictMode remounts components in development. The authorization
      // code is single-use, so we mark it before the fetch to avoid a second
      // token exchange during the dev-only remount.
      lastHandledAuthorizationCode = code;

      setBusy(true);
      try {
        const body = new URLSearchParams({
          grant_type: "authorization_code",
          client_id: appConfig.oidc.clientId,
          code,
          redirect_uri: appConfig.oidc.redirectUri,
          code_verifier: verifier
        });

        const response = await fetch(`${appConfig.oidc.authority}/token`, {
          method: "POST",
          headers: {
            "Content-Type": "application/x-www-form-urlencoded"
          },
          body
        });

        const json = await response.json();
        if (!response.ok) {
          throw new Error(json.error_description || json.error || "Token exchange failed");
        }

        const idClaims = decodeJwt(json.id_token);
        if (!idClaims || idClaims.iss !== appConfig.oidc.issuer || idClaims.nonce !== expectedNonce) {
          throw new Error("ID token validation failed");
        }

        await saveTokens(json);
        setAuthStatus("Login completed. Tokens are stored in memory.");
        window.history.replaceState({}, document.title, "/");
      } catch (error) {
        if (error.message !== "Code not valid") {
          lastHandledAuthorizationCode = null;
        }
        setAuthStatus(`Login failed: ${error.message}`);
      } finally {
        sessionStorage.removeItem(pkceStorageKey);
        setBusy(false);
      }
    }

    handleCallback();
  }, []);

  async function fetchUserInfoClaims(accessToken) {
    const response = await fetch(`${appConfig.oidc.authority}/userinfo`, {
      headers: {
        Authorization: `Bearer ${accessToken}`
      }
    });

    if (!response.ok) {
      return null;
    }

    return response.json();
  }

  async function saveTokens(tokenResponse) {
    const accessClaims = decodeJwt(tokenResponse.access_token);
    const userInfoClaims = await fetchUserInfoClaims(tokenResponse.access_token);
    setTokens({
      accessToken: tokenResponse.access_token,
      refreshToken: tokenResponse.refresh_token,
      idToken: tokenResponse.id_token,
      expiresAt: accessClaims?.exp ?? null,
      userInfoClaims
    });
  }

  async function login() {
    if (!configured) {
      setAuthStatus(`Missing frontend configuration: ${missingConfig.map(([name]) => name).join(", ")}`);
      return;
    }

    setBusy(true);
    try {
      lastHandledAuthorizationCode = null;
      const state = randomString(32);
      const nonce = randomString(32);
      const verifier = randomString(96);
      const challenge = await sha256Base64Url(verifier);

      sessionStorage.setItem(pkceStorageKey, JSON.stringify({ state, nonce, verifier }));

      const params = new URLSearchParams({
        client_id: appConfig.oidc.clientId,
        redirect_uri: appConfig.oidc.redirectUri,
        response_type: "code",
        scope: appConfig.oidc.scope,
        state,
        nonce,
        code_challenge: challenge,
        code_challenge_method: "S256"
      });

      window.location.assign(`${appConfig.oidc.authority}/auth?${params.toString()}`);
    } finally {
      setBusy(false);
    }
  }

  async function refreshTokens() {
    if (!tokens?.refreshToken) {
      throw new Error("No refresh token in memory.");
    }

    const body = new URLSearchParams({
      grant_type: "refresh_token",
      client_id: appConfig.oidc.clientId,
      refresh_token: tokens.refreshToken
    });

    const response = await fetch(`${appConfig.oidc.authority}/token`, {
      method: "POST",
      headers: {
        "Content-Type": "application/x-www-form-urlencoded"
      },
      body
    });

    const json = await response.json();
    if (!response.ok) {
      clearSession();
      throw new Error(json.error_description || json.error || "Refresh token rejected");
    }

    await saveTokens(json);
    setAuthStatus("Tokens refreshed with refresh_token grant.");
    return json.access_token;
  }

  async function ensureAccessToken() {
    if (!tokens?.accessToken) {
      throw new Error("You must login first.");
    }

    if (tokenIsExpired(tokens.expiresAt)) {
      return refreshTokens();
    }

    return tokens.accessToken;
  }

  function clearSession() {
    setTokens(null);
    setAuthStatus("Logged out. Tokens cleared from memory.");
  }

  function logout() {
    const idTokenHint = tokens?.idToken;
    clearSession();

    const params = new URLSearchParams({
      post_logout_redirect_uri: appConfig.oidc.postLogoutRedirectUri,
      client_id: appConfig.oidc.clientId
    });

    if (idTokenHint) {
      params.set("id_token_hint", idTokenHint);
    }

    window.location.assign(`${appConfig.oidc.authority}/logout?${params.toString()}`);
  }

  async function callApi(method, path) {
    if (!configured) {
      setAuthStatus(`Missing frontend configuration: ${missingConfig.map(([name]) => name).join(", ")}`);
      return;
    }

    setBusy(true);
    try {
      const accessToken = await ensureAccessToken();
      const response = await fetch(`${appConfig.apiBaseUrl}${path}`, {
        method,
        headers: {
          Authorization: `Bearer ${accessToken}`,
          "Content-Type": "application/json"
        }
      });

      const text = await response.text();
      let body = text;
      try {
        body = JSON.stringify(JSON.parse(text), null, 2);
      } catch {
        if (!text) {
          body = "";
        }
      }

      setApiResults((current) => [
        {
          request: `${method} ${path}`,
          status: response.status,
          body
        },
        ...current
      ]);

      if (response.status === 401) {
        setAuthStatus("API returned 401. The access token is invalid, missing, or expired.");
      }
    } catch (error) {
      setApiResults((current) => [
        {
          request: `${method} ${path}`,
          status: "client-error",
          body: error.message
        },
        ...current
      ]);
    } finally {
      setBusy(false);
    }
  }

  return (
    <div style={styles.page}>
      <div style={styles.card}>
        <h1 style={styles.title}>Keycloak Identity & Authorization Demo</h1>
        <p style={styles.text}>{authStatus}</p>

        <div style={styles.row}>
          <button disabled={busy || !configured} onClick={login} style={styles.button}>
            Login
          </button>
          <button disabled={busy || !tokens} onClick={logout} style={styles.button}>
            Logout
          </button>
          <button
            disabled={busy || !tokens?.refreshToken}
            onClick={async () => {
              setBusy(true);
              try {
                await refreshTokens();
              } catch (error) {
                setAuthStatus(`Refresh failed: ${error.message}`);
              } finally {
                setBusy(false);
              }
            }}
            style={styles.button}
          >
            Refresh token
          </button>
        </div>

        <div style={styles.row}>
          <button disabled={busy || !configured} onClick={() => callApi("GET", "/orders")} style={styles.button}>
            Call GET /orders
          </button>
          <button disabled={busy || !configured} onClick={() => callApi("POST", "/orders")} style={styles.button}>
            Call POST /orders
          </button>
          <button disabled={busy || !configured} onClick={() => callApi("GET", "/admin/health")} style={styles.button}>
            Call GET /admin/health
          </button>
        </div>

        <div style={styles.row}>
          <button
            disabled={busy || !configured}
            onClick={() => callApi("GET", "/tenants/tenantA/orders")}
            style={styles.button}
          >
            Call GET /tenants/tenantA/orders
          </button>
          <button
            disabled={busy || !configured}
            onClick={() => callApi("GET", "/tenants/tenantB/orders")}
            style={styles.button}
          >
            Call GET /tenants/tenantB/orders
          </button>
        </div>

        <section>
          <details style={styles.details} open>
            <summary style={styles.summary}>Access Token Claims</summary>
            <pre style={styles.pre}>
              {accessTokenClaims
                ? JSON.stringify(accessTokenClaims, null, 2)
                : "Login to inspect access_token claims."}
            </pre>
          </details>
        </section>

        <section>
          <details style={styles.details}>
            <summary style={styles.summary}>ID Token Claims</summary>
            <pre style={styles.pre}>
              {idTokenClaims ? JSON.stringify(idTokenClaims, null, 2) : "Login to inspect the ID token."}
            </pre>
          </details>
        </section>

        <section>
          <details style={styles.details}>
            <summary style={styles.summary}>Refresh Token Claims</summary>
            <pre style={styles.pre}>
              {refreshTokenClaims
                ? JSON.stringify(refreshTokenClaims, null, 2)
                : "Refresh tokens may be opaque. If this stays empty, Keycloak is not returning a JWT refresh token."}
            </pre>
          </details>
        </section>

        <section>
          <h2 style={styles.subtitle}>API Responses</h2>
          <div style={styles.results}>
            {apiResults.length === 0 ? (
              <p style={styles.text}>No API calls yet.</p>
            ) : (
              apiResults.map((result, index) => (
                <div key={`${result.request}-${index}`} style={styles.resultCard}>
                  <strong>{result.request}</strong>
                  <div>Status: {result.status}</div>
                  <pre style={styles.pre}>{result.body || "(empty body)"}</pre>
                </div>
              ))
            )}
          </div>
        </section>
      </div>
    </div>
  );
}

const styles = {
  page: {
    minHeight: "100vh",
    background: "#f3f4f6",
    color: "#111827",
    fontFamily: "ui-sans-serif, system-ui, sans-serif",
    padding: "24px"
  },
  card: {
    maxWidth: "1100px",
    margin: "0 auto",
    background: "#ffffff",
    border: "1px solid #d1d5db",
    borderRadius: "12px",
    padding: "24px",
    boxShadow: "0 8px 24px rgba(17, 24, 39, 0.08)"
  },
  title: {
    marginTop: 0
  },
  subtitle: {
    marginBottom: "8px"
  },
  details: {
    border: "1px solid #d1d5db",
    borderRadius: "8px",
    padding: "12px",
    marginBottom: "12px",
    background: "#f9fafb"
  },
  summary: {
    cursor: "pointer",
    fontWeight: 600,
    marginBottom: "12px"
  },
  text: {
    margin: "8px 0 16px"
  },
  row: {
    display: "flex",
    flexWrap: "wrap",
    gap: "12px",
    marginBottom: "12px"
  },
  button: {
    border: "none",
    borderRadius: "8px",
    background: "#2563eb",
    color: "#ffffff",
    padding: "10px 14px",
    cursor: "pointer"
  },
  pre: {
    margin: 0,
    padding: "12px",
    background: "#111827",
    color: "#e5e7eb",
    borderRadius: "8px",
    overflowX: "auto",
    whiteSpace: "pre-wrap"
  },
  results: {
    display: "grid",
    gap: "12px"
  },
  resultCard: {
    border: "1px solid #d1d5db",
    borderRadius: "8px",
    padding: "12px"
  }
};
