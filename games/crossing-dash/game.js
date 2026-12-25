(() => {
  const LANES = 3;
  const STEP_SECONDS = 1 / 60;
  const SPEED_STEPS = [1, 2, 4, 8];
  const GATE_SPACING = 0.55;
  const BASE_SCROLL = 0.5;
  const SCROLL_PER_SCORE = 0.012;
  const MAX_SCROLL = 1.6;
  const PLAYER_Y = 0.78;
  const PLAYER_SLIDE = 14;
  const GATE_HEIGHT = 0.05;
  const SWIPE_DISTANCE = 30;
  const BUTTON_SIZE = 56;
  const AGENT_LOOKAHEAD = 0.5;
  const FEEDBACK_SECONDS = 0.7;
  const STREAK_INTERVAL = 5;

  const COLORS = {
    field: "#14193a",
    lane: "#1d2450",
    keyline: "#f3ecd8",
    shadow: "#080b1f",
    gate: "#7a4fd1",
    open: "#2fc7a0",
    player: "#ffb84d",
    danger: "#e5584f",
    ink: "#10152e",
    paper: "#f6ead1",
    lavender: "#c5a6f4",
    blue: "#5867a8",
    teal: "#24626d"
  };

  const params = new URLSearchParams(location.search);
  const playtestSeconds = Number(params.get("playtest")) || 0;
  const agentMode = params.has("agent") || playtestSeconds > 0;
  const startSpeed = Number(params.get("speed")) || 1;

  const canvas = document.getElementById("screen");
  const ctx = canvas.getContext("2d");

  let width = 0;
  let height = 0;
  let state;
  let speedIndex = Math.max(0, SPEED_STEPS.indexOf(startSpeed));
  let best = Number(localStorage.getItem("crossing-dash-best")) || 0;
  let playtestElapsed = 0;

  function newState(phase) {
    return {
      phase,
      lane: 1,
      playerX: 1,
      gates: [],
      nextGateY: -0.2,
      score: 0,
      streak: 0,
      feedbackTime: 0,
      flash: 0,
      newBest: false
    };
  }

  function scrollSpeed() {
    return Math.min(MAX_SCROLL, BASE_SCROLL + state.score * SCROLL_PER_SCORE);
  }

  function spawnGate() {
    state.gates.push({
      y: state.nextGateY,
      open: Math.floor(Math.random() * LANES),
      passed: false,
      clearTime: 0,
      hitLane: null
    });
    state.nextGateY -= GATE_SPACING;
  }

  function startRun() {
    state = newState("playing");
    for (let i = 0; i < 4; i++) spawnGate();
  }

  function endRun(gate) {
    state.phase = "over";
    state.flash = 1;
    state.feedbackTime = 0;
    gate.hitLane = state.lane;
    if (state.score > best) {
      state.newBest = true;
      best = state.score;
      localStorage.setItem("crossing-dash-best", String(best));
    }
  }

  function moveLane(direction) {
    if (state.phase !== "playing") return;
    state.lane = Math.max(0, Math.min(LANES - 1, state.lane + direction));
  }

  function cycleSpeed() {
    speedIndex = (speedIndex + 1) % SPEED_STEPS.length;
  }

  function agentSteer() {
    const upcoming = state.gates.find(g => !g.passed && g.y + GATE_HEIGHT > PLAYER_Y - AGENT_LOOKAHEAD);
    if (!upcoming) return;
    if (upcoming.open < state.lane) moveLane(-1);
    else if (upcoming.open > state.lane) moveLane(1);
  }

  function step() {
    state.feedbackTime = Math.max(0, state.feedbackTime - STEP_SECONDS);
    state.gates.forEach(g => { g.clearTime = Math.max(0, g.clearTime - STEP_SECONDS); });
    if (state.phase === "over") {
      state.flash = Math.max(0, state.flash - STEP_SECONDS * 2);
      return;
    }
    if (state.phase !== "playing") return;
    if (agentMode) agentSteer();

    state.playerX += (state.lane - state.playerX) * Math.min(1, PLAYER_SLIDE * STEP_SECONDS);
    const dy = scrollSpeed() * STEP_SECONDS;
    state.gates.forEach(g => { g.y += dy; });
    state.nextGateY += dy;

    for (const gate of state.gates) {
      const crossing = gate.y + GATE_HEIGHT > PLAYER_Y && gate.y < PLAYER_Y;
      if (crossing && !gate.passed && state.lane !== gate.open) {
        endRun(gate);
        return;
      }
      if (!gate.passed && gate.y > PLAYER_Y) {
        gate.passed = true;
        state.score += 1;
        state.streak += 1;
        state.feedbackTime = FEEDBACK_SECONDS;
        gate.clearTime = FEEDBACK_SECONDS;
      }
    }
    state.gates = state.gates.filter(g => g.y < 1.2);
    while (state.gates.length < 4) spawnGate();
  }

  function startOrRestart() {
    if (state.phase !== "playing") startRun();
  }

  function resize() {
    const dpr = window.devicePixelRatio || 1;
    width = window.innerWidth;
    height = window.innerHeight;
    canvas.width = Math.round(width * dpr);
    canvas.height = Math.round(height * dpr);
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  }

  function playfield() {
    const fieldWidth = Math.min(width, 520);
    return { x: (width - fieldWidth) / 2, w: fieldWidth };
  }

  function outlinedRect(x, y, w, h, fill) {
    ctx.fillStyle = COLORS.ink;
    ctx.fillRect(x + 4, y + 5, w, h);
    ctx.fillStyle = fill;
    ctx.fillRect(x, y, w, h);
    ctx.strokeStyle = COLORS.ink;
    ctx.lineWidth = 3;
    ctx.strokeRect(x, y, w, h);
  }

  function line(x1, y1, x2, y2, color = COLORS.ink, thickness = 2) {
    ctx.beginPath();
    ctx.moveTo(x1, y1);
    ctx.lineTo(x2, y2);
    ctx.strokeStyle = color;
    ctx.lineWidth = thickness;
    ctx.stroke();
  }

  function circle(x, y, radius, fill, outline = true) {
    ctx.beginPath();
    ctx.arc(x, y, radius, 0, Math.PI * 2);
    ctx.fillStyle = fill;
    ctx.fill();
    if (!outline) return;
    ctx.strokeStyle = COLORS.ink;
    ctx.lineWidth = 2;
    ctx.stroke();
  }

  function text(label, x, y, size, color = COLORS.keyline, maxWidth = width - 32) {
    ctx.fillStyle = color;
    ctx.font = `900 ${size}px system-ui, sans-serif`;
    ctx.textAlign = "center";
    ctx.fillText(label, x, y, maxWidth);
  }

  function burst(x, y, rx, ry, fill) {
    ctx.beginPath();
    for (let i = 0; i < 24; i++) {
      const angle = -Math.PI / 2 + i * Math.PI / 12;
      const radius = i % 2 ? 0.76 : 1;
      const px = x + Math.cos(angle) * rx * radius;
      const py = y + Math.sin(angle) * ry * radius;
      if (i === 0) ctx.moveTo(px, py);
      else ctx.lineTo(px, py);
    }
    ctx.closePath();
    ctx.fillStyle = fill;
    ctx.fill();
    ctx.strokeStyle = COLORS.ink;
    ctx.lineWidth = 3;
    ctx.stroke();
  }

  function drawBackground(fx, fw, laneW) {
    ctx.fillStyle = COLORS.ink;
    ctx.fillRect(0, 0, width, height);
    ctx.fillStyle = COLORS.blue;
    ctx.fillRect(fx, 0, fw, height);

    for (let i = 0; i < LANES; i++) {
      ctx.fillStyle = i % 2 ? "#35497c" : "#3e558b";
      ctx.fillRect(fx + i * laneW + 2, 0, laneW - 4, height);
      for (let y = -24; y < height; y += 84) {
        line(fx + i * laneW + 8, y + 60, fx + (i + 1) * laneW - 8, y + 42, "#52659a", 2);
      }
    }
    for (let i = 1; i < LANES; i++) {
      line(fx + i * laneW, 0, fx + i * laneW, height, COLORS.ink, 3);
      line(fx + i * laneW + 3, 0, fx + i * laneW + 3, height, "#6b79ac", 1);
    }
    for (let y = 110; y < height; y += 22) {
      circle(fx + 9, y, 1.5, COLORS.lavender, false);
      circle(fx + fw - 9, y + 10, 1.5, COLORS.lavender, false);
    }
    ctx.strokeStyle = COLORS.ink;
    ctx.lineWidth = 6;
    ctx.strokeRect(fx, 0, fw, height);
  }

  function drawGate(gate, fx, laneW) {
    const gy = gate.y * height;
    const gh = GATE_HEIGHT * height;
    for (let i = 0; i < LANES; i++) {
      const x = fx + i * laneW + 6;
      const w = laneW - 12;
      const hit = i === gate.hitLane;
      if (i === gate.open && !hit) {
        ctx.fillStyle = gate.clearTime > 0 ? COLORS.open : "#234c62";
        ctx.fillRect(x, gy, w, gh);
        ctx.strokeStyle = COLORS.open;
        ctx.lineWidth = 3;
        ctx.strokeRect(x, gy, w, gh);
        text("GO", x + w / 2, gy + gh * 0.68, Math.max(10, Math.min(18, gh * 0.55)), COLORS.paper, w - 4);
      } else {
        outlinedRect(x, gy, w, gh, hit ? COLORS.danger : COLORS.gate);
        ctx.fillStyle = hit ? "#ffb8a0" : COLORS.lavender;
        ctx.fillRect(x + 5, gy + 5, Math.max(0, w - 10), Math.max(2, gh * 0.2));
        line(x + 8, gy + gh - 7, x + w - 8, gy + gh - 7, COLORS.ink, 2);
        text("×", x + w / 2, gy + gh * 0.8, Math.max(12, Math.min(26, gh * 0.8)), COLORS.ink, w - 8);
      }
    }
  }

  function drawTraveler(px, py, size) {
    ctx.beginPath();
    ctx.moveTo(px, py - size * 0.8);
    ctx.lineTo(px + size * 0.9, py + size);
    ctx.lineTo(px, py + size * 0.65);
    ctx.lineTo(px - size * 0.9, py + size);
    ctx.closePath();
    ctx.fillStyle = state.phase === "over" ? COLORS.danger : COLORS.player;
    ctx.fill();
    ctx.strokeStyle = COLORS.ink;
    ctx.lineWidth = 3;
    ctx.stroke();
    circle(px, py - size * 0.35, size * 0.46, COLORS.paper);
    ctx.fillStyle = COLORS.teal;
    ctx.fillRect(px - size * 0.32, py - size * 0.43, size * 0.64, size * 0.18);
    line(px - size * 0.35, py + size * 0.46, px + size * 0.35, py + size * 0.46, COLORS.ink, 2);
  }

  function drawHud() {
    outlinedRect(12, 12, 106, 57, COLORS.paper);
    text("GATES", 65, 29, 11, COLORS.ink, 96);
    const scoreSize = state.feedbackTime > 0 ? 32 : 28;
    text(String(state.score), 65, 59, scoreSize, COLORS.ink, 96);
    text(`BEST ${best}`, 65, 88, 12, COLORS.paper, 105);

    const speedButton = speedButtonRect();
    outlinedRect(speedButton.x, speedButton.y, speedButton.w, speedButton.h, COLORS.paper);
    text(`${SPEED_STEPS[speedIndex]}x`, speedButton.x + speedButton.w / 2, speedButton.y + 24, 16, COLORS.ink);
  }

  function drawFeedback() {
    if (state.phase !== "playing" || state.feedbackTime <= 0) return;
    const milestone = state.streak % STREAK_INTERVAL === 0;
    const label = milestone ? `${state.streak} GATES!` : "NICE! +1";
    const x = width / 2;
    const y = Math.max(145, height * 0.28);
    burst(x + 4, y + 5, Math.min(112, width * 0.32), 38, COLORS.ink);
    burst(x, y, Math.min(112, width * 0.32), 38, milestone ? COLORS.player : COLORS.paper);
    text(label, x, y + 8, 24, COLORS.ink, Math.min(180, width - 56));
  }

  function drawOverlay() {
    if (state.phase === "playing") return;
    ctx.fillStyle = "rgba(8, 11, 31, 0.72)";
    ctx.fillRect(0, 0, width, height);
    const panelWidth = Math.min(width - 36, 380);
    const panelHeight = Math.min(320, height * 0.7);
    const left = (width - panelWidth) / 2;
    const top = (height - panelHeight) / 2;
    outlinedRect(left, top, panelWidth, panelHeight, COLORS.paper);
    const isOver = state.phase === "over";
    burst(width / 2 + 3, top + panelHeight * 0.25 + 4, panelWidth * 0.42, panelHeight * 0.21, COLORS.ink);
    burst(width / 2, top + panelHeight * 0.25, panelWidth * 0.42, panelHeight * 0.21, isOver ? COLORS.danger : COLORS.lavender);
    text(isOver ? "BONK!" : "CROSSING", width / 2, top + panelHeight * 0.25 + 8, Math.min(37, panelWidth * 0.12), COLORS.ink, panelWidth * 0.7);
    if (!isOver) text("DASH", width / 2, top + panelHeight * 0.54, 28, COLORS.ink, panelWidth - 24);
    if (isOver) {
      text("Gate closed", width / 2, top + panelHeight * 0.54, 22, COLORS.ink, panelWidth - 24);
      text(`Score ${state.score}`, width / 2, top + panelHeight * 0.65, 20, COLORS.ink, panelWidth - 24);
      if (state.newBest) text("NEW PERSONAL BEST!", width / 2, top + panelHeight * 0.75, 15, COLORS.gate, panelWidth - 24);
    } else {
      text("Find the open gate!", width / 2, top + panelHeight * 0.67, 16, COLORS.ink, panelWidth - 24);
    }
    text(isOver ? "TAP / SPACE TO RETRY" : "TAP / SPACE TO START", width / 2, top + panelHeight * 0.86, 16, COLORS.ink, panelWidth - 24);
    text("Tap, swipe or use arrow keys", width / 2, top + panelHeight * 0.94, 12, COLORS.teal, panelWidth - 24);
  }

  function speedButtonRect() {
    return { x: width - BUTTON_SIZE - 12, y: 12, w: BUTTON_SIZE, h: 36 };
  }

  function draw() {
    const { x: fx, w: fw } = playfield();
    const laneW = fw / LANES;
    drawBackground(fx, fw, laneW);

    ctx.save();
    if (state.flash > 0 && !window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      ctx.translate(Math.sin(state.flash * 45) * state.flash * 6, 0);
    }
    for (const gate of state.gates) drawGate(gate, fx, laneW);
    const px = fx + (state.playerX + 0.5) * laneW;
    const py = PLAYER_Y * height;
    const size = laneW * 0.22;
    drawTraveler(px, py, size);
    ctx.restore();

    drawHud();
    drawFeedback();
    drawOverlay();
  }

  function inButton(px, py) {
    const b = speedButtonRect();
    return px >= b.x && px <= b.x + b.w && py >= b.y && py <= b.y + b.h;
  }

  let touchStart = null;

  canvas.addEventListener("pointerdown", e => {
    if (inButton(e.clientX, e.clientY)) {
      cycleSpeed();
      touchStart = null;
      return;
    }
    if (state.phase !== "playing") {
      startRun();
      touchStart = null;
      return;
    }
    touchStart = { x: e.clientX, y: e.clientY };
  });

  canvas.addEventListener("pointerup", e => {
    if (!touchStart) return;
    const dx = e.clientX - touchStart.x;
    if (Math.abs(dx) >= SWIPE_DISTANCE) moveLane(dx < 0 ? -1 : 1);
    else moveLane(e.clientX < width / 2 ? -1 : 1);
    touchStart = null;
  });

  window.addEventListener("keydown", e => {
    const key = e.key.toLowerCase();
    if (key === "arrowleft" || key === "a") moveLane(-1);
    else if (key === "arrowright" || key === "d") moveLane(1);
    else if (key === "f") cycleSpeed();
    else if (key === " " || key === "enter") startOrRestart();
    else return;
    e.preventDefault();
  });

  window.addEventListener("resize", resize);

  function reportPlaytest() {
    window.playtest = { score: state.score, phase: state.phase, seconds: Math.round(playtestElapsed) };
    console.log("playtest", JSON.stringify(window.playtest));
  }

  let lastTime = performance.now();
  let accumulator = 0;
  let lastReport = 0;

  function frame(now) {
    accumulator += Math.min(0.1, (now - lastTime) / 1000) * SPEED_STEPS[speedIndex];
    lastTime = now;
    while (accumulator >= STEP_SECONDS) {
      step();
      accumulator -= STEP_SECONDS;
      if (playtestSeconds) {
        playtestElapsed += STEP_SECONDS;
        if (state.phase === "over") startRun();
        if (playtestElapsed - lastReport >= 1) {
          lastReport = playtestElapsed;
          reportPlaytest();
        }
        if (playtestElapsed >= playtestSeconds) {
          reportPlaytest();
          draw();
          return;
        }
      }
    }
    draw();
    requestAnimationFrame(frame);
  }

  resize();
  state = newState("title");
  if (agentMode || playtestSeconds) startRun();
  requestAnimationFrame(frame);
})();
