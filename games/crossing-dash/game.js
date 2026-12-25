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
    danger: "#e5584f"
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

  function laneCenter(lane) {
    return (lane + 0.5) / LANES;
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
    ctx.fillStyle = COLORS.shadow;
    ctx.fillRect(x + 4, y + 4, w, h);
    ctx.fillStyle = fill;
    ctx.fillRect(x, y, w, h);
    ctx.strokeStyle = COLORS.keyline;
    ctx.lineWidth = 2;
    ctx.strokeRect(x, y, w, h);
  }

  function text(label, x, y, size, color = COLORS.keyline) {
    ctx.fillStyle = color;
    ctx.font = `700 ${size}px system-ui, sans-serif`;
    ctx.textAlign = "center";
    ctx.fillText(label, x, y);
  }

  function speedButtonRect() {
    return { x: width - BUTTON_SIZE - 12, y: 12, w: BUTTON_SIZE, h: 36 };
  }

  function draw() {
    const { x: fx, w: fw } = playfield();
    const laneW = fw / LANES;
    ctx.fillStyle = COLORS.field;
    ctx.fillRect(0, 0, width, height);
    for (let i = 0; i < LANES; i++) {
      ctx.fillStyle = i % 2 ? COLORS.field : COLORS.lane;
      ctx.fillRect(fx + i * laneW, 0, laneW, height);
    }
    ctx.strokeStyle = COLORS.keyline;
    ctx.lineWidth = 1;
    ctx.strokeRect(fx, 0, fw, height);

    ctx.save();
    if (state.flash > 0 && !window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      ctx.translate(Math.sin(state.flash * 45) * state.flash * 6, 0);
    }
    for (const gate of state.gates) {
      const gy = gate.y * height;
      const gh = GATE_HEIGHT * height;
      for (let i = 0; i < LANES; i++) {
        const isOpen = i === gate.open;
        if (i === gate.hitLane) {
          outlinedRect(fx + i * laneW + 6, gy, laneW - 12, gh, COLORS.danger);
        } else if (isOpen && gate.clearTime > 0) {
          outlinedRect(fx + i * laneW + 6, gy, laneW - 12, gh, COLORS.open);
        } else if (isOpen) {
          ctx.strokeStyle = COLORS.open;
          ctx.lineWidth = 3;
          ctx.strokeRect(fx + i * laneW + 6, gy, laneW - 12, gh);
        } else {
          outlinedRect(fx + i * laneW + 6, gy, laneW - 12, gh, COLORS.gate);
        }
      }
    }

    const px = fx + (state.playerX + 0.5) * laneW;
    const py = PLAYER_Y * height;
    const size = laneW * 0.22;
    ctx.fillStyle = COLORS.shadow;
    ctx.beginPath();
    ctx.moveTo(px + 4, py - size + 4);
    ctx.lineTo(px + size + 4, py + size + 4);
    ctx.lineTo(px - size + 4, py + size + 4);
    ctx.closePath();
    ctx.fill();
    ctx.fillStyle = state.phase === "over" ? COLORS.danger : COLORS.player;
    ctx.beginPath();
    ctx.moveTo(px, py - size);
    ctx.lineTo(px + size, py + size);
    ctx.lineTo(px - size, py + size);
    ctx.closePath();
    ctx.fill();
    ctx.strokeStyle = COLORS.keyline;
    ctx.lineWidth = 2;
    ctx.stroke();
    ctx.restore();

    const scoreSize = state.feedbackTime > 0 ? 50 : 44;
    text(String(state.score), width / 2, 56, scoreSize);
    text(`BEST ${best}`, width / 2, 80, 14);
    if (state.phase === "playing" && state.feedbackTime > 0) {
      const milestone = state.streak % STREAK_INTERVAL === 0;
      const label = milestone ? `${state.streak} GATES!` : "NICE! +1";
      text(label, width / 2, Math.max(110, height * 0.25), 22, milestone ? COLORS.player : COLORS.open);
    }

    const speedButton = speedButtonRect();
    outlinedRect(speedButton.x, speedButton.y, speedButton.w, speedButton.h, COLORS.lane);
    text(`${SPEED_STEPS[speedIndex]}x`, speedButton.x + speedButton.w / 2, speedButton.y + 24, 16);

    if (state.phase !== "playing") {
      ctx.fillStyle = "rgba(8, 11, 31, 0.72)";
      ctx.fillRect(0, 0, width, height);
      const title = state.phase === "over" ? "Gate closed" : "Crossing Dash";
      text(title, width / 2, height * 0.4, Math.min(44, width / 9));
      if (state.phase === "over") text(`Score ${state.score}`, width / 2, height * 0.4 + 40, 22);
      if (state.newBest) text("NEW PERSONAL BEST!", width / 2, height * 0.4 - 40, 18, COLORS.player);
      text("Tap or press Space to run", width / 2, height * 0.4 + 80, 18, COLORS.player);
      text("Tap sides or swipe to change lane", width / 2, height * 0.4 + 110, 14);
    }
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
