const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

const source = fs.readFileSync(path.join(__dirname, "..", "game.js"), "utf8");

function game({ lanes = [], best = 0, reducedMotion = false, search = "" } = {}) {
  const labels = [];
  const colors = [];
  const translations = [];
  const logs = [];
  const storage = new Map([["crossing-dash-best", String(best)]]);
  const listeners = {};
  const context = {
    fillRect() { colors.push(this.fillStyle); },
    strokeRect() {},
    fillText(label) { labels.push(label); },
    setTransform() {},
    save() {},
    restore() {},
    translate(x) { translations.push(x); },
    beginPath() {},
    arc() {},
    moveTo() {},
    lineTo() {},
    closePath() {},
    fill() {},
    stroke() {}
  };
  const canvas = {
    getContext() { return context; },
    addEventListener(name, callback) { listeners[name] = callback; }
  };
  let nextFrame;
  let time = 0;
  let laneIndex = 0;
  const math = Object.create(Math);
  math.random = () => ((lanes[laneIndex++] ?? 1) + 0.5) / 3;
  const sandbox = {
    Math: math,
    URLSearchParams,
    location: { search },
    console: { log(...args) { logs.push(args); } },
    document: { getElementById() { return canvas; } },
    localStorage: {
      getItem(key) { return storage.get(key); },
      setItem(key, value) { storage.set(key, value); }
    },
    performance: { now() { return 0; } },
    requestAnimationFrame(callback) { nextFrame = callback; },
    window: {
      innerWidth: 390,
      innerHeight: 780,
      devicePixelRatio: 1,
      matchMedia() { return { matches: reducedMotion }; },
      addEventListener(name, callback) { listeners[name] = callback; }
    }
  };
  vm.runInNewContext(source, sandbox);

  function frame() {
    labels.length = 0;
    colors.length = 0;
    translations.length = 0;
    time += 1000 / 60;
    nextFrame(time);
  }

  function advanceUntil(label, limit = 1200) {
    for (let i = 0; i < limit; i++) {
      frame();
      if (labels.includes(label)) return;
    }
    assert.fail(`Never displayed ${label}`);
  }

  return {
    labels, colors, translations, storage, logs, frame, advanceUntil,
    get playtest() { return sandbox.window.playtest; },
    start() { listeners.keydown({ key: " ", preventDefault() {} }); }
  };
}

test("clearing gates shows success and a five-gate milestone", () => {
  const run = game();
  run.start();
  run.advanceUntil("NICE! +1");
  assert.ok(run.colors.includes("#2fc7a0"));
  run.advanceUntil("5 GATES!");
  assert.ok(run.labels.includes("5"));
});

test("collision highlights the lane and celebrates only a new best", () => {
  const run = game({ lanes: [1, 0] });
  run.start();
  run.advanceUntil("Gate closed");
  assert.ok(run.labels.includes("BONK!"));
  assert.ok(run.colors.includes("#e5584f"));
  assert.ok(run.labels.includes("Score 1"));
  assert.ok(run.labels.includes("NEW PERSONAL BEST!"));
  assert.equal(run.storage.get("crossing-dash-best"), "1");
  assert.ok(run.translations.length > 0);

  run.start();
  run.advanceUntil("NICE! +1");
  assert.ok(!run.labels.includes("NEW PERSONAL BEST!"));

  const tied = game({ lanes: [1, 0], best: 1, reducedMotion: true });
  tied.start();
  tied.advanceUntil("Gate closed");
  assert.ok(!tied.labels.includes("NEW PERSONAL BEST!"));
  assert.equal(tied.translations.length, 0);
});

test("agent playtest navigates changing lanes and reports its outcome", () => {
  const lanes = Array.from({ length: 100 }, (_, i) => i % 3);
  const run = game({ lanes, search: "?playtest=20&speed=8" });
  for (let i = 0; i < 200 && !run.playtest?.done; i++) run.frame();
  assert.equal(run.playtest?.done, true);
  assert.equal(run.playtest.seconds, 20);
  assert.ok(run.playtest.gates >= 15);
  assert.equal(run.playtest.losses, 0);
  assert.equal(run.logs.length, 20);
});
