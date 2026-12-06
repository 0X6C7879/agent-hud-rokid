import wx from "wx";
import { copy } from "./copy.js";

const storageKey = "agent-hud-rokid-pair";

export const savedPair = () =>
  JSON.parse(localStorage.getItem(storageKey) || "null");
export const savePair = (pair) =>
  localStorage.setItem(storageKey, JSON.stringify(pair));

export function parsePair(link) {
  const payload = /^agenthud:\/\/pair\?payload=([\w-]{1,256})$/.exec(
    link.trim(),
  )?.[1];
  if (!payload) throw new Error(copy.badPair);
  // The QR payload is ASCII JSON encoded as unpadded base64url.
  const alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";
  let decoded = "";
  let bits = 0;
  let byte = 0;
  for (const char of payload) {
    byte = (byte << 6) | alphabet.indexOf(char);
    bits += 6;
    if (bits >= 8) {
      bits -= 8;
      decoded += String.fromCharCode((byte >> bits) & 255);
    }
  }
  const pair = JSON.parse(decoded);
  // The Agent HUD app's own invitation uses self-signed HTTPS, which AIUI's network APIs cannot trust.
  if (pair?.certificateSHA256) throw new Error(copy.appInvite);
  const match = /^http:\/\/((?:\d{1,3}\.){3}\d{1,3}):8787$/.exec(
    pair?.endpoint,
  );
  const ip = match?.[1];
  if (
    pair?.schemaVersion !== 1 ||
    typeof pair.token !== "string" ||
    !/^[\w-]{43}$/.test(pair?.token) ||
    !ip ||
    ip
      .split(".")
      .some(
        (octet) => Number(octet) > 255 || String(Number(octet)) !== octet,
      ) ||
    !/^(?:127\.|10\.|192\.168\.|172\.(?:1[6-9]|2\d|3[01])\.)/.test(ip)
  )
    throw new Error(copy.badPair);
  return { endpoint: pair.endpoint, token: pair.token };
}

const auth = (pair) => ({ Authorization: `Bearer ${pair.token}` });

export async function request(pair, path, { signal, etag, body } = {}) {
  const response = await fetch(pair.endpoint + path, {
    method: body ? "POST" : "GET",
    headers: {
      ...auth(pair),
      ...(etag ? { "If-None-Match": etag } : {}),
      ...(body ? { "Content-Type": "application/json" } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
    timeout: body ? 155000 : 45000,
    signal,
  });
  if (response.status === 304) return null;
  const data = await response.json();
  if (!response.ok) {
    const error = new Error(
      response.status === 401 ? copy.pair : copy.disconnected,
    );
    error.status = response.status;
    error.receipt = data;
    throw error;
  }
  return { data, etag: response.headers.get("etag") };
}

export function followView(pair, render, fail) {
  const controller = new AbortController();
  const { signal } = controller;
  let timer;
  let stream;
  let etag;
  let revision;
  const stop = () => {
    controller.abort();
    if (timer !== undefined) clearTimeout(timer);
    stream?.close();
  };
  const failed = (error) => {
    if (signal.aborted) return;
    stop();
    fail(error);
  };
  const refresh = async () => {
    const result = await request(pair, "/v1/view", { etag, signal });
    if (!signal.aborted && result) {
      etag = result.etag;
      revision = result.data.revision;
      render(result.data);
    }
  };
  const poll = async () => {
    await refresh();
    if (!signal.aborted) timer = setTimeout(() => poll().catch(failed), 3000);
  };
  const start = async () => {
    if (typeof wx.createEventSource !== "function") return poll();
    await refresh();
    if (signal.aborted) return;
    stream = wx.createEventSource({
      url: pair.endpoint + "/v1/events",
      header: auth(pair),
    });
    stream.onMessage(({ data }) => {
      if (JSON.parse(data).revision !== revision) refresh().catch(failed);
    });
    stream.onError(() => failed(new Error(copy.disconnected)));
  };
  start().catch(failed);
  return stop;
}
