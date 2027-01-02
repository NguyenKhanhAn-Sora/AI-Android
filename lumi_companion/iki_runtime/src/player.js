import { IkiMotion, IkiPlayer } from '@ikijs/engine';
import { loadIkiModel, StandardParameter } from '@ikijs/format';

let player;
let motion;
let speaking = false;
let closeMouth = false;
let frame;

window.lumi = {
  expression(id) {
    if (!motion) return;
    if (id === 'stop') motion.stopExpression();
    else if (!motion.playExpression(id)) throw new Error(`Unknown expression: ${id}`);
  },
  motion(id) {
    if (motion && !motion.playMotion(id, 0)) throw new Error(`Unknown motion: ${id}`);
  },
  loop(id) {
    if (motion && !motion.setLoop(id)) throw new Error(`Unknown loop: ${id}`);
  },
  speaking(value) {
    speaking = value;
    if (!value) closeMouth = true;
  },
  destroy() {
    cancelAnimationFrame(frame);
    player?.destroy();
    player = undefined;
    motion = undefined;
  },
};

async function start() {
  const response = await fetch('/model.iki');
  if (!response.ok) throw new Error(`Model load failed: ${response.status}`);
  const model = loadIkiModel(await response.text());
  player = new IkiPlayer(document.querySelector('canvas'));
  const result = await player.load(model);
  if (result.failedTextures.length) throw new Error('Model texture could not be loaded');
  motion = new IkiMotion(
    model,
    (id) => player.getParameter(id),
    (id, value) => player.setParameter(id, value),
  );
  const tick = (now) => {
    motion.update(now);
    if (speaking) {
      player.setParameter(StandardParameter.MouthOpen, 0.18 + 0.52 * Math.abs(Math.sin(now / 140)));
    } else if (closeMouth) {
      player.setParameter(StandardParameter.MouthOpen, 0);
      closeMouth = false;
    }
    frame = requestAnimationFrame(tick);
  };
  frame = requestAnimationFrame(tick);
  player.start();
  window.LumiHost.ready();
}

start().catch((error) => window.LumiHost.error(String(error)));
