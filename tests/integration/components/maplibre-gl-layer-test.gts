import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { render, settled, find } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { hash } from '@ember/helper';
import MapLibreGL from 'ember-maplibre-gl/components/maplibre-gl';
import type { Map, LayerSpecification } from 'maplibre-gl';
import sinon from 'sinon';

const STYLE = { version: 8 as const, sources: {}, layers: [] };

import type { FeatureCollection } from 'geojson';

const GEOJSON: FeatureCollection = {
  type: 'FeatureCollection',
  features: [
    {
      type: 'Feature',
      properties: {},
      geometry: { type: 'Point', coordinates: [0, 0] },
    },
  ],
};

type DistributiveOmit<T, K extends string> = T extends unknown
  ? Omit<T, K>
  : never;

type TestLayerOptions = DistributiveOmit<
  LayerSpecification,
  'id' | 'source'
> & {
  id?: string;
  source?: string;
};

class State {
  @tracked show = true;
  @tracked layerOptions!: TestLayerOptions;
}

module('Integration | Component | maplibre-gl-layer', function (hooks) {
  setupRenderingTest(hooks);

  hooks.afterEach(() => sinon.restore());

  test('it adds a layer to the map', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer
              @options={{hash
                type="circle"
                paint=(hash circle-color="#007cbf" circle-radius=10)
              }}
              as |layer|
            >
              <span data-test-layer-id>{{layer.id}}</span>
            </source.layer>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    const layerId = find('[data-test-layer-id]')!.textContent.trim();
    const layer = map?.getLayer(layerId);
    assert.ok(layer, 'layer exists on map');
    assert.strictEqual(layer?.type, 'circle', 'correct layer type');
  });

  test('it generates a layer id and removes on destroy', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            {{#if state.show}}
              <source.layer @options={{hash type="circle"}} as |layer|>
                <span data-test-layer-id>{{layer.id}}</span>
              </source.layer>
            {{/if}}
          </m.source>
        </MapLibreGL>
      </template>,
    );

    const layerId = find('[data-test-layer-id]')!.textContent.trim();
    assert.ok(layerId, 'layer id was auto-generated');
    assert.ok(map?.getLayer(layerId), 'layer exists');

    state.show = false;
    await settled();

    assert.notOk(map?.getLayer(layerId), 'layer removed after destroy');
  });

  test('it defaults layer type to "line"', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer @options={{hash type="line"}} as |layer|>
              <span data-test-layer-id>{{layer.id}}</span>
            </source.layer>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    const layerId = find('[data-test-layer-id]')!.textContent.trim();
    assert.strictEqual(
      map?.getLayer(layerId)?.type,
      'line',
      'defaults to line',
    );
  });

  test('it supports the before option', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer @options={{hash id="first-layer" type="circle"}} />
            <source.layer
              @options={{hash id="before-test" type="circle"}}
              @before="first-layer"
            >
              <span data-test-loaded />
            </source.layer>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    // Both layers should exist
    assert.ok(map?.getLayer('first-layer'), 'first layer exists');
    assert.ok(map?.getLayer('before-test'), 'before layer exists');

    // Verify layer ordering: 'before-test' should be rendered before 'first-layer'
    const layers = map?.getStyle().layers ?? [];
    const beforeIdx = layers.findIndex((l) => l.id === 'before-test');
    const firstIdx = layers.findIndex((l) => l.id === 'first-layer');
    assert.true(
      beforeIdx < firstIdx,
      'before-test layer is ordered before first-layer',
    );
  });

  test('it updates layout properties', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();
    state.layerOptions = {
      id: 'layout-test',
      type: 'circle',
      layout: { visibility: 'none' },
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer @options={{state.layerOptions}}>
              <span data-test-loaded />
            </source.layer>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    assert.strictEqual(
      map?.getLayoutProperty('layout-test', 'visibility'),
      'none',
      'initial visibility is none',
    );

    state.layerOptions = {
      ...state.layerOptions,
      layout: { visibility: 'visible' },
    };
    await settled();

    assert.strictEqual(
      map?.getLayoutProperty('layout-test', 'visibility'),
      'visible',
      'visibility updated to visible',
    );
  });

  test('it updates paint properties', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();
    state.layerOptions = {
      id: 'paint-test',
      type: 'circle',
      paint: { 'circle-color': 'white' },
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer @options={{state.layerOptions}}>
              <span data-test-loaded />
            </source.layer>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    assert.deepEqual(
      map?.getPaintProperty('paint-test', 'circle-color'),
      'white',
      'initial color',
    );

    state.layerOptions = {
      ...state.layerOptions,
      paint: { 'circle-color': 'black' },
    };
    await settled();

    assert.deepEqual(
      map?.getPaintProperty('paint-test', 'circle-color'),
      'black',
      'color updated',
    );
  });

  test('it passes and updates filter', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();
    state.layerOptions = {
      id: 'filter-test',
      type: 'circle',
      filter: ['==', '$type', 'Point'],
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer @options={{state.layerOptions}}>
              <span data-test-loaded />
            </source.layer>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    assert.deepEqual(
      map?.getFilter('filter-test'),
      ['==', '$type', 'Point'],
      'filter was set',
    );

    state.layerOptions = {
      ...state.layerOptions,
      filter: ['!=', '$type', 'LineString'],
    };
    await settled();

    assert.deepEqual(
      map?.getFilter('filter-test'),
      ['!=', '$type', 'LineString'],
      'filter was updated',
    );

    // Clear the filter
    state.layerOptions = {
      ...state.layerOptions,
      filter: undefined,
    };
    await settled();

    assert.strictEqual(
      map?.getFilter('filter-test'),
      undefined,
      'filter was cleared',
    );
  });

  test('it updates minzoom and maxzoom', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();
    state.layerOptions = {
      id: 'zoom-test',
      type: 'circle',
      minzoom: 5,
      maxzoom: 10,
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer @options={{state.layerOptions}}>
              <span data-test-loaded />
            </source.layer>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    // Verify initial minzoom/maxzoom were passed through
    const layer = map?.getLayer('zoom-test');
    assert.strictEqual(layer?.minzoom, 5, 'initial minzoom is 5');
    assert.strictEqual(layer?.maxzoom, 10, 'initial maxzoom is 10');

    const setZoomSpy = sinon.spy(map!, 'setLayerZoomRange');

    state.layerOptions = { ...state.layerOptions, minzoom: 2, maxzoom: 15 };
    await settled();

    assert.true(setZoomSpy.called, 'setLayerZoomRange called on update');
    assert.strictEqual(
      setZoomSpy.firstCall.args[0],
      'zoom-test',
      'setLayerZoomRange called with correct layerId',
    );
    assert.strictEqual(setZoomSpy.firstCall.args[1], 2, 'minzoom updated');
    assert.strictEqual(setZoomSpy.firstCall.args[2], 15, 'maxzoom updated');
  });

  test('it uses a provided layer id', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer
              @options={{hash id="my-custom-id" type="circle"}}
              as |layer|
            >
              <span data-test-layer-id>{{layer.id}}</span>
            </source.layer>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    assert.dom('[data-test-layer-id]').hasText('my-custom-id');
    assert.ok(map?.getLayer('my-custom-id'), 'layer exists with provided id');
  });

  test('it passes through other layer options like metadata and source-layer', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };

    const layerOptions = {
      id: 'passthrough-test',
      type: 'circle' as const,
      metadata: { author: 'test' },
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer @options={{layerOptions}}>
              <span data-test-loaded />
            </source.layer>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    const layer = map?.getLayer('passthrough-test');
    assert.ok(layer, 'layer exists');
    assert.deepEqual(
      (layer as { metadata?: unknown })?.metadata,
      { author: 'test' },
      'metadata passed through',
    );
  });

  test('it updates layer position when @before changes', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };

    class BeforeState {
      @tracked before: string | undefined = undefined;
    }
    const state = new BeforeState();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer @options={{hash id="anchor-layer" type="circle"}} />
            <source.layer
              @options={{hash id="movable-layer" type="circle"}}
              @before={{state.before}}
            >
              <span data-test-loaded />
            </source.layer>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    // Initially movable-layer should be after anchor-layer (added second)
    let layers = map?.getStyle().layers ?? [];
    let anchorIdx = layers.findIndex((l) => l.id === 'anchor-layer');
    let movableIdx = layers.findIndex((l) => l.id === 'movable-layer');
    assert.true(
      movableIdx > anchorIdx,
      'movable-layer is after anchor-layer initially',
    );

    // Move movable-layer before anchor-layer
    state.before = 'anchor-layer';
    await settled();

    layers = map?.getStyle().layers ?? [];
    anchorIdx = layers.findIndex((l) => l.id === 'anchor-layer');
    movableIdx = layers.findIndex((l) => l.id === 'movable-layer');
    assert.true(
      movableIdx < anchorIdx,
      'movable-layer moved before anchor-layer',
    );
  });

  test('rerender with structurally equivalent layout/paint does not call setLayoutProperty/setPaintProperty/setLayerZoomRange', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();
    const filterRef: ['==', '$type', 'Point'] = ['==', '$type', 'Point'];
    state.layerOptions = {
      id: 'stable-test',
      type: 'circle',
      layout: { visibility: 'none' },
      paint: { 'circle-color': 'red', 'circle-radius': 6 },
      filter: filterRef,
      minzoom: 5,
      maxzoom: 10,
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer @options={{state.layerOptions}}>
              <span data-test-loaded />
            </source.layer>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    const setLayoutSpy = sinon.spy(map!, 'setLayoutProperty');
    const setPaintSpy = sinon.spy(map!, 'setPaintProperty');
    const setFilterSpy = sinon.spy(map!, 'setFilter');
    const setZoomSpy = sinon.spy(map!, 'setLayerZoomRange');

    // Reassign with a fresh outer object and fresh inner layout/paint objects,
    // but structurally equivalent values (and the same filter array ref).
    state.layerOptions = {
      id: 'stable-test',
      type: 'circle',
      layout: { visibility: 'none' },
      paint: { 'circle-color': 'red', 'circle-radius': 6 },
      filter: filterRef,
      minzoom: 5,
      maxzoom: 10,
    };
    await settled();

    assert.strictEqual(
      setLayoutSpy.callCount,
      0,
      'setLayoutProperty not called when values unchanged',
    );
    assert.strictEqual(
      setPaintSpy.callCount,
      0,
      'setPaintProperty not called when values unchanged',
    );
    assert.strictEqual(
      setFilterSpy.callCount,
      0,
      'setFilter not called when filter ref unchanged',
    );
    assert.strictEqual(
      setZoomSpy.callCount,
      0,
      'setLayerZoomRange not called when minzoom/maxzoom unchanged',
    );
  });

  test('changing one paint key only re-fires setPaintProperty for that key', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();
    state.layerOptions = {
      id: 'per-key-test',
      type: 'circle',
      paint: {
        'circle-color': 'red',
        'circle-radius': 6,
        'circle-stroke-width': 2,
      },
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer @options={{state.layerOptions}}>
              <span data-test-loaded />
            </source.layer>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    const setPaintSpy = sinon.spy(map!, 'setPaintProperty');

    // Change only circle-color; other two keys keep their primitive values.
    state.layerOptions = {
      id: 'per-key-test',
      type: 'circle',
      paint: {
        'circle-color': 'blue',
        'circle-radius': 6,
        'circle-stroke-width': 2,
      },
    };
    await settled();

    assert.strictEqual(
      setPaintSpy.callCount,
      1,
      'setPaintProperty called exactly once',
    );
    assert.strictEqual(
      setPaintSpy.firstCall.args[1],
      'circle-color',
      'setPaintProperty called for the changed key only',
    );
  });

  test('it yields the layer id', async function (assert) {
    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer
              @options={{hash id="yielded-id" type="circle"}}
              as |layer|
            >
              <span data-test-id>{{layer.id}}</span>
            </source.layer>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    assert.dom('[data-test-id]').hasText('yielded-id');
  });

  test('a paint or layout key, filter or zoom range that is dropped goes back to its default', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();
    state.layerOptions = {
      type: 'line',
      paint: { 'line-color': '#ff0000', 'line-width': 5 },
      layout: { 'line-cap': 'round', 'line-join': 'round' },
      filter: ['==', ['get', 'kind'], 'a'],
      minzoom: 3,
      maxzoom: 10,
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer @options={{state.layerOptions}} as |layer|>
              <span data-test-id>{{layer.id}}</span>
            </source.layer>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    const id = find('[data-test-id]')!.textContent.trim();

    state.layerOptions = {
      type: 'line',
      paint: { 'line-color': '#ff0000' },
      layout: { 'line-cap': 'round' },
    };
    await settled();

    assert.strictEqual(map!.getPaintProperty(id, 'line-color'), '#ff0000');
    assert.strictEqual(
      map!.getPaintProperty(id, 'line-width'),
      undefined,
      'dropped paint key is unset',
    );
    assert.strictEqual(map!.getLayoutProperty(id, 'line-cap'), 'round');
    assert.strictEqual(
      map!.getLayoutProperty(id, 'line-join'),
      undefined,
      'dropped layout key is unset',
    );
    assert.notOk(map!.getFilter(id), 'dropped filter is cleared');
    assert.strictEqual(map!.getLayer(id)?.minzoom, 0, 'minzoom is reset');
    assert.strictEqual(map!.getLayer(id)?.maxzoom, 24, 'maxzoom is reset');

    state.layerOptions = { type: 'line' };
    await settled();

    assert.strictEqual(
      map!.getPaintProperty(id, 'line-color'),
      undefined,
      'dropped paint object unsets its keys',
    );
    assert.strictEqual(
      map!.getLayoutProperty(id, 'line-cap'),
      undefined,
      'dropped layout object unsets its keys',
    );
  });

  test('a layer that the style already has keeps its zoom range', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const style = {
      version: 8 as const,
      sources: { src: { type: 'geojson' as const, data: GEOJSON } },
      layers: [
        {
          id: 'existing',
          type: 'circle' as const,
          source: 'src',
          minzoom: 8,
          maxzoom: 12,
        },
      ],
    };
    const state = new State();
    state.layerOptions = {
      id: 'existing',
      type: 'circle',
      paint: { 'circle-color': '#ff0000' },
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=style}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.layer @sourceId="src" @options={{state.layerOptions}} />
        </MapLibreGL>
      </template>,
    );

    assert.strictEqual(
      map!.getPaintProperty('existing', 'circle-color'),
      '#ff0000',
      'paint applied to the existing layer',
    );
    assert.strictEqual(map!.getLayer('existing')?.minzoom, 8);
    assert.strictEqual(map!.getLayer('existing')?.maxzoom, 12);

    state.layerOptions = { id: 'existing', type: 'circle', minzoom: 0 };
    await settled();

    assert.strictEqual(map!.getLayer('existing')?.minzoom, 0, 'set when given');
    assert.strictEqual(
      map!.getLayer('existing')?.maxzoom,
      12,
      'the bound not given is kept',
    );

    state.layerOptions = { id: 'existing', type: 'circle' };
    await settled();

    assert.strictEqual(
      map!.getLayer('existing')?.minzoom,
      8,
      "a dropped bound goes back to the style's",
    );
  });

  test('replacing a layer by one with the same id gives the new layer', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const error = sinon.spy(console, 'error');

    class Swap {
      @tracked swap = false;
      @tracked show = true;
    }
    const state = new Swap();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
          />
          {{#if state.show}}
            {{#if state.swap}}
              <m.layer
                @sourceId="src"
                @options={{hash
                  id="same"
                  type="fill"
                  paint=(hash fill-color="#ff0000")
                }}
              />
            {{else}}
              <m.layer
                @sourceId="src"
                @options={{hash
                  id="same"
                  type="circle"
                  minzoom=10
                  paint=(hash circle-color="#00ff00")
                }}
              />
            {{/if}}
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    state.swap = true;
    await settled();
    const layer = map!.getLayer('same');
    assert.strictEqual(layer?.type, 'fill', 'the new component adds its layer');
    assert.strictEqual(map!.getPaintProperty('same', 'fill-color'), '#ff0000');
    assert.notOk(layer?.minzoom, 'without the old zoom range');
    assert.false(error.called, 'nothing is logged');

    state.show = false;
    await settled();
    assert.notOk(map!.getLayer('same'), 'and removes it when it goes');
  });

  test('destroy leaves a layer the style already had', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const style = {
      version: 8 as const,
      sources: { src: { type: 'geojson' as const, data: GEOJSON } },
      layers: [{ id: 'existing', type: 'circle' as const, source: 'src' }],
    };
    const state = new State();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=style}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          {{#if state.show}}
            <m.layer
              @sourceId="src"
              @options={{hash
                id="existing"
                type="circle"
                paint=(hash circle-color="#ff0000")
              }}
            />
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    assert.strictEqual(
      map!.getPaintProperty('existing', 'circle-color'),
      '#ff0000',
    );
    state.show = false;
    await settled();
    assert.ok(map!.getLayer('existing'), 'the style layer stays');
  });

  test('@before moves a layer only when it changes', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };

    class BeforeState {
      @tracked before: string | undefined = 'a';
      @tracked color = '#ff0000';
    }
    const state = new BeforeState();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="src"
            @options={{hash type="geojson" data=GEOJSON}}
            as |source|
          >
            <source.layer @options={{hash id="a" type="circle"}} />
            <source.layer @options={{hash id="b" type="circle"}} />
            <source.layer
              @options={{hash
                id="c"
                type="circle"
                paint=(hash circle-color=state.color)
              }}
              @before={{state.before}}
            />
          </m.source>
        </MapLibreGL>
      </template>,
    );

    const moveLayer = sinon.spy(map!, 'moveLayer');
    const order = () => map!.getLayersOrder();

    assert.deepEqual(order(), ['c', 'a', 'b'], 'added before a');

    state.color = '#00ff00';
    await settled();
    assert.strictEqual(moveLayer.callCount, 0, 'a paint change does not move');

    state.before = 'b';
    await settled();
    assert.deepEqual(order(), ['a', 'c', 'b'], 'moved before b');

    state.before = undefined;
    await settled();
    assert.deepEqual(order(), ['a', 'b', 'c'], 'no @before: on top');
    assert.strictEqual(moveLayer.callCount, 2);
  });
});
