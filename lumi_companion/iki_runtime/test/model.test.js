import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { IkiMotion } from '@ikijs/engine';
import { loadIkiModel } from '@ikijs/format';

test('Lumi exposes every supported expression, motion and loop', () => {
  const model = loadIkiModel(readFileSync('../assets/Lumi-Animation/lumi.iki', 'utf8'));
  const values = new Map(model.parameters.map((item) => [item.id, item.default]));
  const motion = new IkiMotion(model, (id) => values.get(id), (id, value) => values.set(id, value));
  for (const id of ['smile', 'laugh', 'wink', 'angry', 'sad', 'surprised', 'shy', 'nervous', 'relieved', 'smug', 'unimpressed']) {
    assert.equal(motion.playExpression(id), true, id);
  }
  for (const id of ['Nod', 'Shake', 'Tilt', 'Flinch', 'Bounce', 'Droop', 'Wink', 'Giggle', 'Bow', 'TurnAway', 'WaveR', 'WaveL']) {
    assert.equal(motion.playMotion(id, 0), true, id);
  }
  for (const id of ['Idle', 'Listening', 'Thinking', 'Swaying']) {
    assert.equal(motion.setLoop(id), true, id);
  }
});
