import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import MapLibreGLOn from 'ember-maplibre-gl/components/maplibre-gl-on';
import type { Evented, Listener } from 'maplibre-gl';

class State {
  @tracked show = true;
}

module('Integration | Component | maplibre-gl-on', function (hooks) {
  setupRenderingTest(hooks);

  test('it subscribes to the event on the event source', async function (assert) {
    const done = assert.async();

    const event = { type: 'zoom' };

    const eventSource = {
      on(eventName: string, cb: (ev: unknown) => void) {
        assert.strictEqual(eventName, 'zoom', 'subscribes to event name');
        setTimeout(() => cb(event), 0);
      },
      off() {},
    } as unknown as Evented;

    const onEvent = (ev: unknown) => {
      assert.strictEqual(ev, event, 'sends event to the action');
      done();
    };

    await render(
      <template>
        <MapLibreGLOn
          @event="zoom"
          @action={{onEvent}}
          @eventSource={{eventSource}}
        />
      </template>,
    );
  });

  test('it takes a layerId to target', async function (assert) {
    assert.expect(5);
    const done = assert.async();

    const event = { type: 'click' };

    const eventSource = {
      on(eventName: string, layerId: string, cb: (ev: unknown) => void) {
        assert.strictEqual(eventName, 'click', 'subscribes to event name');
        assert.strictEqual(layerId, 'my-layer', 'passes on layer');
        setTimeout(() => cb(event), 0);
      },
      off(eventName: string, layerId: string) {
        assert.strictEqual(eventName, 'click', 'unsubscribes to event name');
        assert.strictEqual(layerId, 'my-layer', 'passes on layer');
      },
    } as unknown as Evented;

    const onEvent = (ev: unknown) => {
      assert.strictEqual(ev, event, 'sends event to the action');
      done();
    };

    await render(
      <template>
        <MapLibreGLOn
          @event="click"
          @layerId="my-layer"
          @action={{onEvent}}
          @eventSource={{eventSource}}
        />
      </template>,
    );
  });

  test('it cleans up the event listener on destroy', async function (assert) {
    assert.expect(2);

    const eventSource = {
      on(eventName: string) {
        assert.strictEqual(eventName, 'move', 'subscribes to event');
      },
      off(eventName: string) {
        assert.strictEqual(
          eventName,
          'move',
          'unsubscribes from event on destroy',
        );
      },
    } as unknown as Evented;

    const onEvent = () => {};
    const state = new State();

    await render(
      <template>
        {{#if state.show}}
          <MapLibreGLOn
            @event="move"
            @action={{onEvent}}
            @eventSource={{eventSource}}
          />
        {{/if}}
      </template>,
    );

    state.show = false;
    await settled();
  });

  test('it moves the listener when @event or @action changes', async function (assert) {
    const listeners = new globalThis.Map<string, Set<Listener>>();
    const eventSource = {
      on(name: string, cb: Listener) {
        if (!listeners.has(name)) listeners.set(name, new Set());
        listeners.get(name)!.add(cb);
      },
      off(name: string, cb: Listener) {
        listeners.get(name)?.delete(cb);
      },
    };
    const fire = (name: string) => {
      for (const cb of listeners.get(name) ?? []) {
        (cb as (ev: { type: string }) => void)({ type: name });
      }
    };
    const count = () =>
      [...listeners.values()].reduce((sum, set) => sum + set.size, 0);

    class Binding {
      @tracked show = true;
      @tracked event = 'click';
      @tracked action = () => assert.step('first');
    }
    const state = new Binding();

    await render(
      <template>
        {{#if state.show}}
          <MapLibreGLOn
            @event={{state.event}}
            @action={{state.action}}
            @eventSource={{eventSource}}
          />
        {{/if}}
      </template>,
    );

    fire('click');
    fire('dblclick');
    assert.verifySteps(['first']);

    state.event = 'dblclick';
    await settled();

    fire('click');
    fire('dblclick');
    assert.verifySteps(['first'], 'switching events moves the listener');
    assert.strictEqual(count(), 1, 'one listener after the event change');

    state.action = () => assert.step('second');
    await settled();

    fire('dblclick');
    assert.verifySteps(['second'], 'the new action is called, the old is not');
    assert.strictEqual(count(), 1, 'one listener after the action change');

    state.show = false;
    await settled();

    fire('click');
    fire('dblclick');
    assert.verifySteps([], 'no listener is left behind');
    assert.strictEqual(count(), 0);
  });
});
