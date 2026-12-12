"
I check the measures `LmLayoutMetrics` takes of a layout result: crossings, bends, edge length and area. Most tests fill a result by hand with routes of known shape, so the expected numbers are exact.
"
Class {
	#name : 'LmLayoutMetricsTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmLayoutMetricsTest >> metricsOfRoutes: aCollectionOfPointArrays [
	"Answer the metrics of a result with one edge per point array, routed through its points, in a graph of extent 100 @ 100."

	| graph result |
	graph := LmGraph new.
	aCollectionOfPointArrays doWithIndex: [ :points :index |
		graph addNode: index * 2 - 1 extent: 1 @ 1.
		graph addNode: index * 2 extent: 1 @ 1.
		graph addEdgeFromModel: index * 2 - 1 toModel: index * 2 ].
	result := LmLayoutResult on: graph.
	result setExtent: 100 @ 100.
	graph edges
		with: aCollectionOfPointArrays
		do: [ :edge :points | result setRoute: (LmEdgeRoute edge: edge points: points container: graph) ].
	^ result metrics
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testAnEdgeOverANodeCrossesIt [
	"Three nodes in a row, an edge from the first to the third drawn straight through the second."

	| graph result |
	graph := LmGraph new.
	graph layout: LmHorizontalLineLayout new.
	graph nodes: #( #a #b #c ) extent: [ :each | 20 @ 20 ].
	graph addEdgeFromModel: #a toModel: #c.
	result := graph computeLayout.
	self assert: (LmLayoutMetrics new nodeCrossingsIn: result) equals: 1.
	graph addEdgeFromModel: #a toModel: #b.
	self assert: (LmLayoutMetrics new nodeCrossingsIn: graph computeLayout) equals: 1
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testAreaIsTheAreaOfTheExtent [

	self assert: (self metricsOfRoutes: #(  )) area equals: 10000
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testBendsAreTheTurnsOfTheRoutes [

	self
		assert: (self metricsOfRoutes: {
			 {
				 (0 @ 0).
				 (10 @ 0).
				 (10 @ 10).
				 (20 @ 10) }.
			 {
				 (0 @ 20).
				 (5 @ 20).
				 (10 @ 20) } }) bends
		equals: 2
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testConcentratedEdgesCrossAsOneTrunk [
	"On the packages sample, merging edge bundles brings the crossings down (73 to 63 on 2026-12-09). Not on every graph: on the Monticello sample it brings them up since edges cross each layer straight (64 to 70)."

	| graph plain concentrated |
	graph := [ :aBoolean |
		         | g |
		         g := LmSugiyamaLayout samplePackages graph.
		         g layout concentrates: aBoolean.
		         g ].
	plain := (graph value: false) computeLayout metrics crossings.
	concentrated := (graph value: true) computeLayout metrics crossings.
	self assert: concentrated < plain
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testCrossingRoutesCountOneCrossing [

	self
		assert: (self metricsOfRoutes: {
			 {
				 (0 @ 0).
				 (10 @ 10) }.
			 {
				 (0 @ 10).
				 (10 @ 0) } }) crossings
		equals: 1
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testCrossingsAtDifferentPointsCountEach [

	self
		assert: (LmLayoutMetrics new crossingsOf: {
			 {
				 (0 @ 0).
				 (10 @ 0) }.
			 {
				 (0 @ 10).
				 (10 @ 10) }.
			 {
				 (5 @ -5).
				 (5 @ 15) } })
		equals: 2
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testCurvedRoutesAreMeasuredOnTheirDrawing [
	"Crossings of curved routes are counted on the drawn curves, which bulge between their points, not on the polyline through those points."

	| graph result drawn |
	graph := LmSugiyamaLayout samplePackages graph.
	graph router: LmSplineRouter new.
	result := graph computeLayout.
	drawn := graph edges collect: [ :each |
		         | route |
		         route := result routeOf: each.
		         route drawnPoints collect: [ :point | point + (result originOf: route container) ] ].
	self assert: result metrics crossings equals: (LmLayoutMetrics new crossingsOf: drawn)
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testDistantRoutesDoNotCross [

	self
		assert: (self metricsOfRoutes: {
			 {
				 (0 @ 0).
				 (10 @ 10) }.
			 {
				 (20 @ 0).
				 (30 @ 10) }.
			 {
				 (0 @ 20).
				 (10 @ 20) } }) crossings
		equals: 0
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testEachCrossingOfTwoRoutesCounts [

	self
		assert: (self metricsOfRoutes: {
			 {
				 (0 @ 5).
				 (30 @ 5) }.
			 {
				 (5 @ 0).
				 (10 @ 10).
				 (15 @ 0).
				 (20 @ 10) } }) crossings
		equals: 3
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testEdgeLengthSumsTheLengthsOfTheRoutes [

	self
		assert: (self metricsOfRoutes: {
			 {
				 (0 @ 0).
				 (3 @ 4) }.
			 {
				 (0 @ 0).
				 (0 @ 4).
				 (6 @ 4) } }) edgeLength
		equals: 15
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testHiddenEdgesAreNotMeasured [

	| graph result |
	graph := LmGraph new.
	graph nodes: #( 1 2 3 4 ) extent: [ :each | 1 @ 1 ].
	graph addEdgeFromModel: 1 toModel: 2.
	graph addEdgeFromModel: 3 toModel: 4.
	result := LmLayoutResult on: graph.
	result setExtent: 10 @ 10.
	result setRoute: (LmEdgeRoute
		 edge: graph edges first
		 points: {
			 (0 @ 0).
			 (10 @ 10) }
		 container: graph).
	self assert: result metrics edgeLength equals: 200 sqrt.
	self assert: result metrics crossings equals: 0
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testLinksOfATreeHaveNoBend [

	| graph |
	graph := LmGraph new.
	graph nodes: #( #a #b #c ) extent: [ :each | 20 @ 10 ].
	graph
		addEdgeFromModel: #a toModel: #b;
		addEdgeFromModel: #a toModel: #c.
	graph layout: LmTreeLayout new.
	graph router: LmLinkRouter new.
	self assert: (LmLayoutMetrics of: graph computeLayout) bends equals: 0
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testNoSugiyamaSampleRoutesAnEdgeOverANode [
	"Edges leave and enter their nodes through the border facing the next layer and cross each layer straight (J6): with polylines and splines, no Sugiyama sample has an edge over a node. Layers compacted are left out: a layer may tuck under the one before."

	LmSugiyamaLayout samples do: [ :sample |
		| layout |
		layout := sample graph layout.
		((layout isKindOf: LmSugiyamaLayout) and: [ layout compactsLayers ]) ifFalse: [
			{
				LmPolylineRouter.
				LmSplineRouter } do: [ :router |
					| graph crossings |
					graph := sample graph.
					graph router: (router new
						 copySettingsFrom: graph router;
						 yourself).
					crossings := LmLayoutMetrics new nodeCrossingsIn: graph computeLayout.
					self assert: crossings = 0 description: [
						'{1} with {2}: {3} edges over a node' format: {
							sample name.
							router name.
							crossings } ] ] ] ]
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testRoutesInANodeAreMeasuredInGraphCoordinates [

	| graph box result |
	graph := LmGraph new.
	box := graph addNode: #box extent: 20 @ 20.
	graph addNode: #a extent: 1 @ 1 in: box.
	graph addNode: #b extent: 1 @ 1 in: box.
	graph addNode: #c extent: 1 @ 1.
	graph addNode: #d extent: 1 @ 1.
	graph addEdgeFromModel: #a toModel: #b.
	graph addEdgeFromModel: #c toModel: #d.
	result := LmLayoutResult on: graph.
	result setExtent: 200 @ 20.
	result setBounds: (100 @ 0 extent: 20 @ 20) of: box.
	result setRoute: (LmEdgeRoute
		 edge: graph edges first
		 points: {
			 (0 @ 0).
			 (10 @ 10) }
		 container: box).
	result setRoute: (LmEdgeRoute
		 edge: graph edges second
		 points: {
			 (100 @ 10).
			 (110 @ 0) }
		 container: graph).
	self assert: result metrics crossings equals: 1
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testRoutesOnOneLineCrossAnotherRouteOnce [

	self
		assert: (LmLayoutMetrics new crossingsOf: {
			 {
				 (0 @ 0).
				 (10 @ 10) }.
			 {
				 (0 @ 0).
				 (10 @ 10) }.
			 {
				 (0 @ 10).
				 (10 @ 0) } })
		equals: 1
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testRoutesTouchingAtAnEndDoNotCross [

	self
		assert: (self metricsOfRoutes: {
			 {
				 (0 @ 0).
				 (10 @ 0) }.
			 {
				 (10 @ 0).
				 (10 @ 10) }.
			 {
				 (5 @ 0).
				 (5 @ 10) } }) crossings
		equals: 0
]

{ #category : 'tests' }
LmLayoutMetricsTest >> testSummaryNamesEachMeasure [

	self
		assert: (self metricsOfRoutes: {
			 {
				 (0 @ 0).
				 (10 @ 10).
				 (20 @ 0) }.
			 {
				 (0 @ 10).
				 (10 @ 0) } }) summary
		equals: '1 crossing, 1 bend, edge length 42, area 10000'
]
