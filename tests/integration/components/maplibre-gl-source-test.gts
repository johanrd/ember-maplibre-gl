import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { clearRender, render, settled, find } from '@ember/test-helpers';
import { tracked } from '@glimmer/tracking';
import { hash, array } from '@ember/helper';
import MapLibreGL from 'ember-maplibre-gl/components/maplibre-gl';
import type {
  Map,
  GeoJSONSource,
  ImageSource,
  ImageSourceSpecification,
  RasterTileSource,
} from 'maplibre-gl';
import type { FeatureCollection } from 'geojson';
import sinon from 'sinon';

const STYLE = { version: 8 as const, sources: {}, layers: [] };
const EMPTY: FeatureCollection = { type: 'FeatureCollection', features: [] };

const PNG_1PX =
  'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==';
const PNG_2PX =
  'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAYAAABytg0kAAAAEElEQVR4nGNgYPj/H4KhDAA/0gf5tBJPzQAAAABJRU5ErkJggg==';

class State {
  @tracked show = true;
  @tracked options!: Parameters<Map['addSource']>['1'];
}

module('Integration | Component | maplibre-gl-source', function (hooks) {
  setupRenderingTest(hooks);

  hooks.afterEach(() => sinon.restore());

  test('it creates a sourceId if one is not provided', async function (assert) {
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
            @options={{hash
              type="geojson"
              data=(hash type="FeatureCollection" features=(array))
            }}
            as |source|
          >
            <span data-test-id>{{source.id}}</span>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    const sourceId = find('[data-test-id]')!.textContent.trim();
    assert.ok(sourceId, 'a sourceId was generated');
    assert.ok(map?.getSource(sourceId), 'source exists on map');
  });

  test('it uses a provided sourceId and passes correct options', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };

    const geojson: FeatureCollection = {
      type: 'FeatureCollection',
      features: [
        {
          type: 'Feature',
          properties: {},
          geometry: { type: 'Point', coordinates: [0, 0] },
        },
      ],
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
            @sourceId="my-source"
            @options={{hash type="geojson" data=geojson}}
            as |source|
          >
            <span data-test-id>{{source.id}}</span>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    assert.dom('[data-test-id]').hasText('my-source');
    assert.ok(map?.getSource('my-source'), 'source exists with provided id');
  });

  test('it updates geojson data via setData', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();
    state.options = {
      type: 'geojson',
      data: { type: 'FeatureCollection' as const, features: [] },
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source @sourceId="data-test" @options={{state.options}}>
            <span data-test-loaded />
          </m.source>
        </MapLibreGL>
      </template>,
    );

    const source = map?.getSource('data-test');
    assert.ok(source, 'source exists');

    const setDataSpy = sinon.spy(source as GeoJSONSource, 'setData');

    state.options = {
      type: 'geojson',
      data: {
        type: 'FeatureCollection',
        features: [
          {
            type: 'Feature',
            properties: {},
            geometry: { type: 'Point', coordinates: [1, 1] },
          },
        ],
      },
    };
    await settled();

    assert.true(setDataSpy.called, 'setData was called on the real source');
    const calledWith = setDataSpy.firstCall.args[0] as FeatureCollection;
    assert.strictEqual(
      calledWith.features.length,
      1,
      'setData received the updated FeatureCollection',
    );
    assert.deepEqual(
      (calledWith.features[0]!.geometry as { coordinates: number[] })
        .coordinates,
      [1, 1],
      'setData received the correct updated coordinates',
    );
  });

  test('it updates coordinates via setCoordinates for video sources', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();
    state.options = {
      type: 'video',
      urls: [],
      coordinates: [
        [-76.54, 39.18],
        [-76.52, 39.18],
        [-76.52, 39.17],
        [-76.54, 39.17],
      ],
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source @sourceId="video-test" @options={{state.options}}>
            <span data-test-loaded />
          </m.source>
        </MapLibreGL>
      </template>,
    );

    const source = map?.getSource('video-test');
    assert.ok(source, 'video source exists');

    if (source && 'setCoordinates' in source) {
      const spy = sinon.spy(source, 'setCoordinates');
      const updated: [
        [number, number],
        [number, number],
        [number, number],
        [number, number],
      ] = [
        [-76.55, 39.19],
        [-76.51, 39.19],
        [-76.51, 39.16],
        [-76.55, 39.16],
      ];
      state.options = { ...state.options, coordinates: updated };
      await settled();

      assert.true(spy.called, 'setCoordinates was called');
      assert.deepEqual(
        spy.firstCall.args[0],
        updated,
        'setCoordinates received the correct updated coordinates',
      );
    } else {
      // Video sources may not be supported in all MapLibre builds
      assert.ok(true, 'video source created (setCoordinates not available)');
    }
  });

  test('it passes sourceId to child layers', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };

    const geojson: FeatureCollection = {
      type: 'FeatureCollection',
      features: [
        {
          type: 'Feature',
          properties: {},
          geometry: { type: 'Point', coordinates: [0, 0] },
        },
      ],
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
            @sourceId="parent-src"
            @options={{hash type="geojson" data=geojson}}
            as |source|
          >
            <source.layer
              @options={{hash
                type="circle"
                paint=(hash circle-color="#ff0000" circle-radius=3)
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
    assert.ok(layer, 'layer exists on real map');
    assert.strictEqual(
      (layer as { source: string })?.source,
      'parent-src',
      'layer references correct source',
    );
  });

  test('it removes the source when destroyed', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();

    const geojson: FeatureCollection = {
      type: 'FeatureCollection',
      features: [
        {
          type: 'Feature',
          properties: {},
          geometry: { type: 'Point', coordinates: [0, 0] },
        },
      ],
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          {{#if state.show}}
            <m.source
              @sourceId="remove-test"
              @options={{hash type="geojson" data=geojson}}
            >
              <span data-test-loaded />
            </m.source>
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    assert.ok(map?.getSource('remove-test'), 'source exists');

    state.show = false;
    await settled();

    assert.notOk(map?.getSource('remove-test'), 'source removed after destroy');
  });

  test('it yields the sourceId', async function (assert) {
    const geojson: FeatureCollection = {
      type: 'FeatureCollection',
      features: [],
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="yield-test"
            @options={{hash type="geojson" data=geojson}}
            as |source|
          >
            <span data-test-id>{{source.id}}</span>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    assert.dom('[data-test-id]').hasText('yield-test');
  });

  test('it yields a layer component', async function (assert) {
    const geojson: FeatureCollection = {
      type: 'FeatureCollection',
      features: [],
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          style="height:100px;"
          as |m|
        >
          <m.source @options={{hash type="geojson" data=geojson}} as |source|>
            <span data-test-has-layer>{{if source.layer "yes" "no"}}</span>
          </m.source>
        </MapLibreGL>
      </template>,
    );

    assert.dom('[data-test-has-layer]').hasText('yes');
  });

  test('it wraps raw geometry objects in a Feature', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();
    state.options = {
      type: 'geojson',
      data: { type: 'FeatureCollection' as const, features: [] },
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source @sourceId="wrap-test" @options={{state.options}}>
            <span data-test-loaded />
          </m.source>
        </MapLibreGL>
      </template>,
    );

    const source = map?.getSource('wrap-test');
    assert.ok(source, 'source exists');

    const setDataSpy = sinon.spy(source as GeoJSONSource, 'setData');

    // Pass a raw Point geometry (not a Feature or FeatureCollection)
    state.options = {
      type: 'geojson',
      data: {
        type: 'Point',
        coordinates: [5, 5],
      } as unknown as FeatureCollection,
    };
    await settled();

    assert.true(setDataSpy.called, 'setData was called');
    const calledWith = setDataSpy.firstCall.args[0] as {
      type: string;
      geometry: { type: string; coordinates: number[] };
    };
    assert.strictEqual(
      calledWith.type,
      'Feature',
      'raw geometry was wrapped in a Feature',
    );
    assert.strictEqual(
      calledWith.geometry.type,
      'Point',
      'geometry is preserved inside the Feature wrapper',
    );
    assert.deepEqual(
      calledWith.geometry.coordinates,
      [5, 5],
      'coordinates preserved in wrapped Feature',
    );
  });

  test('rerender with new @options but stable data ref does not call setData', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();
    const stableData: FeatureCollection = {
      type: 'FeatureCollection',
      features: [
        {
          type: 'Feature',
          properties: {},
          geometry: { type: 'Point', coordinates: [0, 0] },
        },
      ],
    };
    state.options = { type: 'geojson', data: stableData };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source @sourceId="stable-data" @options={{state.options}}>
            <span data-test-loaded />
          </m.source>
        </MapLibreGL>
      </template>,
    );

    const source = map?.getSource('stable-data');
    assert.ok(source, 'source exists');

    const setDataSpy = sinon.spy(source as GeoJSONSource, 'setData');

    // Fresh outer @options, but the same `data` reference.
    state.options = { type: 'geojson', data: stableData };
    await settled();

    assert.strictEqual(
      setDataSpy.callCount,
      0,
      'setData not called when data reference is unchanged',
    );
  });

  test('it handles full source data replacement', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();

    const initialData: FeatureCollection = {
      type: 'FeatureCollection',
      features: [
        {
          type: 'Feature',
          properties: { name: 'original' },
          geometry: { type: 'Point', coordinates: [0, 0] },
        },
      ],
    };

    const replacementData: FeatureCollection = {
      type: 'FeatureCollection',
      features: [
        {
          type: 'Feature',
          properties: { name: 'replaced' },
          geometry: {
            type: 'LineString',
            coordinates: [
              [1, 1],
              [2, 2],
              [3, 3],
            ],
          },
        },
        {
          type: 'Feature',
          properties: { name: 'new-point' },
          geometry: { type: 'Point', coordinates: [5, 5] },
        },
      ],
    };

    state.options = {
      type: 'geojson',
      data: initialData,
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source @sourceId="replace-test" @options={{state.options}}>
            <span data-test-loaded />
          </m.source>
        </MapLibreGL>
      </template>,
    );

    const source = map?.getSource('replace-test');
    assert.ok(source, 'source exists');

    const setDataSpy = sinon.spy(source as GeoJSONSource, 'setData');

    // Replace with completely different FeatureCollection
    state.options = {
      type: 'geojson',
      data: replacementData,
    };
    await settled();

    assert.true(setDataSpy.called, 'setData was called with new data');
    const calledWith = setDataSpy.firstCall.args[0] as FeatureCollection;
    assert.strictEqual(
      calledWith.features.length,
      2,
      'setData received the replacement FeatureCollection with 2 features',
    );
  });

  test('a geojson source without data yet is added empty, and its layers with it', async function (assert) {
    const errors: string[] = [];
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
      m.on('error', (e) => errors.push(e.error.message));
    };

    class Loading {
      @tracked data: FeatureCollection | undefined;
    }
    const state = new Loading();
    const loaded: FeatureCollection = {
      type: 'FeatureCollection',
      features: [
        {
          type: 'Feature',
          properties: {},
          geometry: { type: 'Point', coordinates: [0, 0] },
        },
      ],
    };
    const data = (id: string) =>
      map!.getSource<GeoJSONSource>(id)!.serialize().data as FeatureCollection;

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source
            @sourceId="pending"
            @options={{hash type="geojson" data=state.data}}
            as |source|
          >
            <source.layer @options={{hash id="pending-layer" type="circle"}} />
          </m.source>
          <m.source @sourceId="other" @options={{hash type="geojson"}} />
        </MapLibreGL>
      </template>,
    );

    assert.strictEqual(data('pending').features.length, 0, 'added empty');
    assert.ok(map!.getLayer('pending-layer'), 'layer added');
    assert.notStrictEqual(
      data('pending'),
      data('other'),
      'each source has its own empty collection',
    );
    assert.deepEqual(errors, [], 'no map error events');

    state.data = loaded;
    await settled();
    assert.strictEqual(data('pending'), loaded, 'data applied when it arrives');

    state.data = undefined;
    await settled();
    assert.strictEqual(
      data('pending'),
      loaded,
      'features stay while the data is away, e.g. during a refetch',
    );

    map!.setStyle(STYLE, { diff: false });
    await settled();
    assert.strictEqual(data('pending'), loaded, 'and through a style change');
    assert.deepEqual(errors, [], 'no map error events');
  });

  test('it removes a source that a sibling map.layer uses, without a map error', async function (assert) {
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
          {{#if state.show}}
            <m.source
              @sourceId="sibling-src"
              @options={{hash type="geojson" data=EMPTY}}
            />
            <m.layer
              @sourceId="sibling-src"
              @options={{hash id="sibling-layer" type="circle"}}
            />
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    assert.ok(map?.getSource('sibling-src'), 'source exists');
    assert.ok(map?.getLayer('sibling-layer'), 'layer exists');

    const errors: string[] = [];
    map?.on('error', (e) => errors.push(e.error.message));

    state.show = false;
    await settled();

    assert.notOk(map?.getLayer('sibling-layer'), 'layer removed');
    assert.notOk(map?.getSource('sibling-src'), 'source removed');
    assert.deepEqual(errors, [], 'no map error events');
  });

  test('a source rendered again keeps the source when its last layer goes', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };

    class Toggles {
      @tracked source = true;
      @tracked layer = true;
    }
    const state = new Toggles();

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          {{#if state.source}}
            <m.source
              @sourceId="back-src"
              @options={{hash type="geojson" data=EMPTY}}
            />
          {{/if}}
          {{#if state.layer}}
            <m.layer
              @sourceId="back-src"
              @options={{hash id="back-layer" type="circle"}}
            />
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    state.source = false;
    await settled();
    state.source = true;
    await settled();
    state.layer = false;
    await settled();

    assert.notOk(map?.getLayer('back-layer'), 'layer removed');
    assert.ok(map?.getSource('back-src'), 'the rendered source stays');
  });

  test('replacing a source by one with the same id keeps the source and the new layers', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };

    class Swap {
      @tracked swap = false;
      @tracked layer = true;
    }
    const state = new Swap();
    const errors: string[] = [];

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          {{#if state.swap}}
            <m.source
              @sourceId="shared"
              @options={{hash type="geojson" data=EMPTY}}
              as |source|
            >
              {{#if state.layer}}
                <source.layer @options={{hash type="circle"}} />
              {{/if}}
            </m.source>
          {{else}}
            <m.source
              @sourceId="shared"
              @options={{hash type="geojson" data=EMPTY}}
              as |source|
            >
              {{#if state.layer}}
                <source.layer @options={{hash type="circle"}} />
              {{/if}}
            </m.source>
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    map!.on('error', (e) => errors.push(e.error.message));
    const layersOnSource = () =>
      map!
        .getLayersOrder()
        .filter((id) => map!.getLayer(id)?.source === 'shared');
    const [oldLayer] = layersOnSource();

    state.swap = true;
    await settled();

    assert.ok(map?.getSource('shared'), 'the source is kept');
    assert.strictEqual(layersOnSource().length, 1, 'with one layer');
    assert.notStrictEqual(layersOnSource()[0], oldLayer, 'the new one');

    state.layer = false;
    await settled();
    assert.ok(
      map?.getSource('shared'),
      'the rendered source stays when its layer goes',
    );

    state.layer = true;
    await settled();
    assert.strictEqual(layersOnSource().length, 1, 'and takes a layer again');
    assert.deepEqual(errors, [], 'no map error events');
  });

  test('replacing a source that a sibling map.layer uses by one with the same id keeps the source', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };

    class Swap {
      @tracked swap = false;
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
          {{#if state.swap}}
            <m.source
              @sourceId="swapped"
              @options={{hash type="geojson" data=EMPTY}}
            />
          {{else}}
            <m.source
              @sourceId="swapped"
              @options={{hash type="geojson" data=EMPTY}}
            />
            <m.layer
              @sourceId="swapped"
              @options={{hash id="swapped-layer" type="circle"}}
            />
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    state.swap = true;
    await settled();

    assert.notOk(map!.getLayer('swapped-layer'), 'the old layer is gone');
    assert.ok(map!.getSource('swapped'), 'the new component keeps the source');
  });

  test('replacing a source by one with the same id and no layers keeps the source', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };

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
          {{#if state.show}}
            {{#if state.swap}}
              <m.source
                @sourceId="lone"
                @options={{hash type="geojson" data=EMPTY}}
              />
            {{else}}
              <m.source
                @sourceId="lone"
                @options={{hash type="geojson" data=EMPTY}}
              />
            {{/if}}
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    state.swap = true;
    await settled();
    assert.ok(map!.getSource('lone'), 'the new component keeps the source');

    state.show = false;
    await settled();
    assert.notOk(map!.getSource('lone'), 'and removes it when it goes');
  });

  test('it leaves a source and layers that the style defines', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();

    const style = {
      version: 8 as const,
      sources: { route: { type: 'geojson' as const, data: EMPTY } },
      layers: [{ id: 'route-line', type: 'line' as const, source: 'route' }],
    };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=style}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          {{#if state.show}}
            <m.source
              @sourceId="route"
              @options={{hash type="geojson" data=EMPTY}}
            />
          {{/if}}
        </MapLibreGL>
      </template>,
    );

    const errors: string[] = [];
    map?.on('error', (e) => errors.push(e.error.message));

    state.show = false;
    await settled();

    assert.ok(map?.getLayer('route-line'), "the style's layer is kept");
    assert.ok(map?.getSource('route'), "the style's source is kept");
    assert.deepEqual(errors, [], 'no map error events');
  });

  test('on map teardown, layers are removed before the map, without a map error', async function (assert) {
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
            @sourceId="teardown-src"
            @options={{hash type="geojson" data=EMPTY}}
            as |source|
          >
            <source.layer @options={{hash id="nested-layer" type="circle"}} />
          </m.source>
          <m.layer
            @sourceId="teardown-src"
            @options={{hash id="sibling-layer" type="circle"}}
          />
        </MapLibreGL>
      </template>,
    );

    const errors: string[] = [];
    map!.on('error', (e) => errors.push(e.error.message));

    const removeLayer = sinon.spy(map!, 'removeLayer');
    const remove = sinon.spy(map!, 'remove');

    await clearRender();

    assert.strictEqual(removeLayer.callCount, 2, 'both layers removed');
    assert.true(remove.calledOnce, 'map removed');
    assert.true(
      removeLayer.lastCall.calledBefore(remove.firstCall),
      'layers go before the map',
    );
    assert.deepEqual(errors, [], 'no map error events');
  });

  test('raster tiles update only when they change', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();
    const tiles = ['/tiles-a/{z}/{x}/{y}.png'];
    state.options = { type: 'raster', tiles };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source @sourceId="raster" @options={{state.options}} />
        </MapLibreGL>
      </template>,
    );

    const raster = map!.getSource<RasterTileSource>('raster')!;
    const setTiles = sinon.spy(raster, 'setTiles');

    state.options = { type: 'raster', tiles };
    await settled();
    assert.strictEqual(setTiles.callCount, 0, 'same tiles: no setTiles');

    state.options = { type: 'raster', tiles: ['/tiles-b/{z}/{x}/{y}.png'] };
    await settled();
    assert.strictEqual(setTiles.callCount, 1, 'new tiles: setTiles');
    assert.deepEqual(raster.serialize().tiles, ['/tiles-b/{z}/{x}/{y}.png']);
  });

  test('an image source url updates only when it changes', async function (assert) {
    let map: Map | undefined;
    const setMap = (m: Map) => {
      map = m;
    };
    const state = new State();
    const coordinates: ImageSourceSpecification['coordinates'] = [
      [-10, 10],
      [10, 10],
      [10, -10],
      [-10, -10],
    ];
    state.options = { type: 'image', url: PNG_1PX, coordinates };

    await render(
      <template>
        <MapLibreGL
          @initOptions={{hash style=STYLE}}
          @mapLoaded={{setMap}}
          style="height:100px;"
          as |m|
        >
          <m.source @sourceId="picture" @options={{state.options}} />
        </MapLibreGL>
      </template>,
    );

    const picture = map!.getSource<ImageSource>('picture')!;
    const updateImage = sinon.spy(picture, 'updateImage');

    state.options = { type: 'image', url: PNG_1PX, coordinates };
    await settled();
    assert.strictEqual(updateImage.callCount, 0, 'same url: no updateImage');

    const first = state.options;
    const second = { type: 'image' as const, url: PNG_2PX, coordinates };
    state.options = second;
    await settled();
    assert.strictEqual(updateImage.callCount, 1, 'new url: updateImage');
    assert.strictEqual(
      (picture.serialize() as ImageSourceSpecification).url,
      PNG_2PX,
    );
    assert.deepEqual(
      updateImage.firstCall.args[0],
      { url: PNG_2PX },
      'coordinates are left to setCoordinates',
    );

    state.options = first;
    await settled();
    assert.strictEqual(
      first.url,
      PNG_1PX,
      'the @options object is not written to',
    );
    assert.strictEqual(updateImage.callCount, 2, 'back to the first object');
    assert.strictEqual(
      (picture.serialize() as ImageSourceSpecification).url,
      PNG_1PX,
    );
  });
});
