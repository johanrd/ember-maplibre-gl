import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import { NavigationControl, ScaleControl, type IControl } from 'maplibre-gl';
import MapLibreGL from 'ember-maplibre-gl/components/maplibre-gl';
import sinon from 'sinon';

const STYLE = { version: 8 as const, sources: {}, layers: [] };

class State {
  @tracked show = true;
}

module('Integration | Component | maplibre-gl-control', function (hooks) {
  setupRenderingTest(hooks);

  test('it renders a control with position', async function (assert) {
    const nav = new NavigationControl();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          style="height:200px;"
          as |map|
        >
          <map.control @control={{nav}} @position="top-right" />
          <span data-test-loaded />
        </MapLibreGL>
      </template>,
    );

    assert
      .dom('.maplibregl-ctrl-zoom-in')
      .exists('navigation control rendered in DOM');
  });

  test('it swaps the control when @control changes', async function (assert) {
    class ControlState {
      @tracked control: NavigationControl | ScaleControl =
        new NavigationControl();
    }
    const state = new ControlState();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          style="height:200px;"
          as |map|
        >
          <map.control @control={{state.control}} @position="top-right" />
          <span data-test-loaded />
        </MapLibreGL>
      </template>,
    );

    assert
      .dom('.maplibregl-ctrl-zoom-in')
      .exists('navigation control rendered initially');

    // Swap to ScaleControl
    state.control = new ScaleControl();
    await settled();

    assert
      .dom('.maplibregl-ctrl-zoom-in')
      .doesNotExist('navigation control removed');
    assert
      .dom('.maplibregl-ctrl-scale')
      .exists('scale control rendered after swap');
  });

  test('it removes the control on destroy', async function (assert) {
    const nav = new NavigationControl();
    const state = new State();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          style="height:200px;"
          as |map|
        >
          {{#if state.show}}
            <map.control @control={{nav}} @position="top-right" />
          {{/if}}
          <span data-test-loaded />
        </MapLibreGL>
      </template>,
    );

    assert.dom('.maplibregl-ctrl-zoom-in').exists('control rendered');

    state.show = false;
    await settled();

    assert
      .dom('.maplibregl-ctrl-zoom-in')
      .doesNotExist('control removed from DOM');
  });

  test('the yielded on listens to the new control after @control changes', async function (assert) {
    class EventedControl {
      listeners = new Set<() => void>();
      element = document.createElement('div');
      onAdd() {
        return this.element;
      }
      onRemove() {
        this.element.remove();
      }
      on(_event: string, listener: () => void) {
        this.listeners.add(listener);
      }
      off(_event: string, listener: () => void) {
        this.listeners.delete(listener);
      }
      fire() {
        for (const listener of this.listeners) listener();
      }
    }

    const first = new EventedControl();
    const second = new EventedControl();

    class ControlState {
      @tracked control: IControl = first;
    }
    const state = new ControlState();
    const onPing = () => assert.step('ping');

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          style="height:200px;"
          as |map|
        >
          <map.control
            @control={{state.control}}
            @position="top-right"
            as |control|
          >
            <control.on @event="ping" @action={{onPing}} />
          </map.control>
        </MapLibreGL>
      </template>,
    );

    first.fire();
    assert.verifySteps(['ping']);

    state.control = second;
    await settled();

    second.fire();
    assert.verifySteps(['ping'], 'listens on the new control');
    assert.strictEqual(first.listeners.size, 0, 'and no longer on the old');

    // A control without events: the listener goes, and the render does not throw.
    state.control = new NavigationControl();
    await settled();

    assert.strictEqual(second.listeners.size, 0, 'listener removed');
    assert.dom('.maplibregl-ctrl-zoom-in').exists('the new control is added');

    state.control = first;
    await settled();
    first.fire();
    assert.verifySteps(['ping'], 'listens again on a control with events');
  });

  test('an undefined @control removes the control and adds none', async function (assert) {
    class ControlState {
      @tracked control?: IControl = new NavigationControl();
    }
    const state = new ControlState();
    const error = sinon.spy(console, 'error');

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          style="height:200px;"
          as |map|
        >
          {{! @glint-expect-error: @control is required }}
          <map.control @control={{state.control}} @position="top-right" />
        </MapLibreGL>
      </template>,
    );

    state.control = undefined;
    await settled();
    assert.dom('.maplibregl-ctrl-zoom-in').doesNotExist();

    state.control = new NavigationControl();
    await settled();
    assert.dom('.maplibregl-ctrl-zoom-in').exists();
    assert.false(error.called, 'nothing is logged');
    error.restore();
  });
});
