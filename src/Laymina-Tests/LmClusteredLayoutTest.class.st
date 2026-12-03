"
I check that an `LmSugiyamaLayout` with `clusters` on lays out the nodes of the nested containers it takes over as one drawing (backlog E11): edges into a cluster change the layers, each cluster encloses its members with its padding, bounds stay relative to the parent, and containers under another layout stay opaque boxes.

## Design Rationale

- Each test builds a small graph of its own, so the reader sees the whole situation: a top-level node and a box holding a few nodes, joined by an edge.
- The tests compare absolute bounds (`LmLayoutResult>>absoluteBoundsOf:`), since bounds relative to a parent hide whether a node moved with its cluster.
"
Class {
	#name : 'LmClusteredLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmClusteredLayoutTest >> boxGraphWithClusters: aBoolean [
	"A node #a and a box #b holding #c and #d, with the edges a->c and c->d; the box inherits the layered layout of the graph."

	| graph box |
	graph := LmGraph new.
	graph layout: (LmSugiyamaLayout new
		 clusters: aBoolean;
		 yourself).
	graph addNode: #a extent: 20 @ 10.
	box := graph addNode: #b extent: 0 @ 0.
	box padding: 5.
	graph addNode: #c extent: 20 @ 10 in: box.
	graph addNode: #d extent: 20 @ 10 in: box.
	graph addEdgeFromModel: #a toModel: #c.
	graph addEdgeFromModel: #c toModel: #d.
	^ graph
]

{ #category : 'private' }
LmClusteredLayoutTest >> layeringOf: aGraph layers: anArray connections: aCollection [
	"The layering of the members of aGraph (leaves only), in the layers of anArray (pairs model, layer), joined by the connections of aCollection (pairs of models), told the clusters of the graph layout."

	| members level layers layering |
	members := aGraph nodes select: [ :each | each isLeaf ].
	level := LmLevel
		         nodes: members
		         extents: (members inject: IdentityDictionary new into: [ :extents :each |
			          extents at: each put: each extent.
			          extents ])
		         edges: aGraph edges.
	layers := IdentityDictionary new.
	anArray do: [ :each | layers at: (aGraph nodeFor: each first) put: each last ].
	layering := LmLayering
		            level: level
		            layers: layers
		            connections: (aCollection collect: [ :each | (aGraph nodeFor: each first) -> (aGraph nodeFor: each last) ]).
	layering clusters: (LmClusteredLevel container: aGraph clusters: (aGraph layout clusteredContainersBelow: aGraph) level: level).
	^ layering
]

{ #category : 'private' }
LmClusteredLayoutTest >> longEdgesGraph [
	"A node a and a box B (padding 7) holding c, d and e, with the edges c->d, d->e, c->e and a->e."

	| graph box |
	graph := LmGraph new.
	graph layout: (LmSugiyamaLayout new
		 clusters: true;
		 yourself).
	graph addNode: #a extent: 20 @ 10.
	box := graph addNode: #B extent: 0 @ 0.
	box padding: 7.
	#( #c #d #e ) do: [ :each | graph addNode: each extent: 20 @ 10 in: box ].
	#( #( #c #d ) #( #d #e ) #( #c #e ) #( #a #e ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	^ graph
]

{ #category : 'private' }
LmClusteredLayoutTest >> longEdgesLayering [

	| graph |
	graph := self longEdgesGraph.
	^ self
		  layeringOf: graph
		  layers: #( #( #a 1 ) #( #c 1 ) #( #d 2 ) #( #e 3 ) )
		  connections: #( #( #c #d ) #( #d #e ) #( #c #e ) #( #a #e ) )
]

{ #category : 'private' }
LmClusteredLayoutTest >> modelsOf: aCollection [

	^ aCollection collect: [ :each | each model ] as: Array
]

{ #category : 'tests' }
LmClusteredLayoutTest >> testAnEdgeIntoAClusterPutsItsTargetInALaterLayer [

	| result |
	result := (self boxGraphWithClusters: true) computeLayout.
	self assert: (result absoluteBoundsOfModel: #c) top > (result absoluteBoundsOfModel: #a) bottom.
	self assert: (result absoluteBoundsOfModel: #d) top > (result absoluteBoundsOfModel: #c) bottom
]

{ #category : 'tests' }
LmClusteredLayoutTest >> testClusterDoesNotOverlapANodeOutsideIt [

	| result |
	result := (self boxGraphWithClusters: true) computeLayout.
	self deny: ((result absoluteBoundsOfModel: #b) intersects: (result absoluteBoundsOfModel: #a))
]

{ #category : 'tests' }
LmClusteredLayoutTest >> testClusterEnclosesItsMembersWithItsPadding [

	| result members |
	result := (self boxGraphWithClusters: true) computeLayout.
	members := (result absoluteBoundsOfModel: #c) merge: (result absoluteBoundsOfModel: #d).
	self assert: (result absoluteBoundsOfModel: #b) equals: (members expandBy: 5)
]

{ #category : 'tests' }
LmClusteredLayoutTest >> testClustersAreOffByDefault [

	self deny: LmSugiyamaLayout new clusters
]

{ #category : 'tests - layering' }
LmClusteredLayoutTest >> testDummyOfAnEdgeInsideAClusterBelongsToIt [

	| layering c e chain |
	layering := self longEdgesLayering.
	c := layering level nodes detect: [ :each | each model = #c ].
	e := layering level nodes detect: [ :each | each model = #e ].
	chain := layering chainOf: c -> e.
	self assert: chain size equals: 3.
	self assert: (layering clusterOf: chain second) model equals: #B
]

{ #category : 'tests - layering' }
LmClusteredLayoutTest >> testDummyOfAnEdgeLeavingAClusterBelongsToTheCommonCluster [

	| layering a e chain |
	layering := self longEdgesLayering.
	a := layering level nodes detect: [ :each | each model = #a ].
	e := layering level nodes detect: [ :each | each model = #e ].
	chain := layering chainOf: a -> e.
	self assert: chain size equals: 3.
	self assert: (layering clusterOf: chain second) isNil
]

{ #category : 'tests' }
LmClusteredLayoutTest >> testEdgeIntoAClusterGetsNoWaypointsOutsideTheDrawing [

	| graph result edge |
	graph := self boxGraphWithClusters: true.
	graph addEdgeFromModel: #a toModel: #d.
	result := graph computeLayout.
	edge := graph edges last.
	self deny: (result absoluteWaypointsOf: edge) isEmpty.
	(result absoluteWaypointsOf: edge) do: [ :each |
		self assert: each y > (result absoluteBoundsOfModel: #a) bottom.
		self assert: each y < (result absoluteBoundsOfModel: #d) top ]
]

{ #category : 'tests - routing' }
LmClusteredLayoutTest >> testEdgeWithAHeadContainerStopsAtTheClusterBorder [

	| graph result edge points |
	graph := self boxGraphWithClusters: true.
	graph router: LmPolylineRouter new.
	edge := graph addEdgeFromModel: #a toModel: #d.
	edge headContainer: (graph nodeFor: #b).
	result := graph computeLayout.
	points := result absolutePointsOf: edge.
	self assert: points last y equals: (result absoluteBoundsOfModel: #b) top
]

{ #category : 'tests' }
LmClusteredLayoutTest >> testGraphExtentEnclosesTheClusters [

	| graph result |
	graph := self boxGraphWithClusters: true.
	result := graph computeLayout.
	self assert: ((0 @ 0 extent: result extent) containsRect: (result absoluteBoundsOfModel: #b))
]

{ #category : 'tests - layering' }
LmClusteredLayoutTest >> testLayerPutInterleavedKeepsTheMembersOfAClusterTogether [

	| layering byModel |
	layering := self twoBoxesLayering.
	byModel := [ :model | layering level nodes detect: [ :each | each model = model ] ].
	layering layerAt: 2 put: (#( #c1 #d1 #c2 #d2 ) collect: byModel).
	self assert: (self modelsOf: (layering layers at: 2)) equals: #( #c1 #c2 #d1 #d2 )
]

{ #category : 'tests - layering' }
LmClusteredLayoutTest >> testLayerPutPlacesEachClusterWhereItsMembersAreOnAverage [

	| layering byModel |
	layering := self twoBoxesLayering.
	byModel := [ :model | layering level nodes detect: [ :each | each model = model ] ].
	layering layerAt: 2 put: (#( #d1 #c1 #d2 #c2 ) collect: byModel).
	self assert: (self modelsOf: (layering layers at: 2)) equals: #( #d1 #d2 #c1 #c2 )
]

{ #category : 'tests - layering' }
LmClusteredLayoutTest >> testLayeringWithoutClustersHasNoExtraGap [

	| graph level |
	graph := self longEdgesGraph.
	level := LmLevel childrenOf: graph.
	self
		assert:
		((LmLayering level: level layers: (level nodes collect: [ :each | each -> 1 ]) asDictionary connections: #(  )) extraGapBelow: 1)
		equals: 0
]

{ #category : 'tests - layering' }
LmClusteredLayoutTest >> testLayersAroundTheBordersOfAClusterAreFartherApartByItsPadding [

	| graph box layering |
	graph := LmGraph new.
	graph layout: LmSugiyamaLayout instanceClusters.
	graph addNode: #a extent: 20 @ 10.
	box := graph addNode: #B extent: 0 @ 0.
	box padding: 7.
	graph addNode: #c extent: 20 @ 10 in: box.
	graph addNode: #f extent: 20 @ 10.
	layering := self layeringOf: graph layers: #( #( #a 1 ) #( #c 2 ) #( #f 3 ) ) connections: #( #( #a #c ) #( #c #f ) ).
	self assert: (layering extraGapBelow: 1) equals: 7.
	self assert: (layering extraGapBelow: 2) equals: 7
]

{ #category : 'tests' }
LmClusteredLayoutTest >> testMemberBoundsAreRelativeToTheirCluster [

	| result box |
	result := (self boxGraphWithClusters: true) computeLayout.
	box := result absoluteBoundsOfModel: #b.
	self assert: (result boundsOfModel: #c) equals: ((result absoluteBoundsOfModel: #c) translateBy: box origin negated)
]

{ #category : 'tests' }
LmClusteredLayoutTest >> testMembersOfAClusterAreContiguousInTheDrawing [

	| result row |
	result := self twoBoxesGraph computeLayout.
	row := #( #c1 #c2 #d1 #d2 ) sorted: [ :x :y | (result absoluteBoundsOfModel: x) left <= (result absoluteBoundsOfModel: y) left ].
	self assert: ((row first: 2) asSet = #( #c1 #c2 ) asSet or: [ (row first: 2) asSet = #( #d1 #d2 ) asSet ])
]

{ #category : 'tests - layering' }
LmClusteredLayoutTest >> testNodeBelongsToItsCluster [

	| layering |
	layering := self longEdgesLayering.
	self assert: (layering clusterOf: (layering level nodes detect: [ :each | each model = #c ])) model equals: #B.
	self assert: (layering clusterOf: (layering level nodes detect: [ :each | each model = #a ])) isNil
]

{ #category : 'tests' }
LmClusteredLayoutTest >> testOnlyNestedContainersWithClustersOnAreClusters [

	| graph layout clustered opaque inner |
	graph := LmGraph new.
	layout := LmSugiyamaLayout new
		          clusters: true;
		          yourself.
	graph layout: layout.
	clustered := graph addNode: #clustered extent: 0 @ 0.
	inner := graph addNode: #inner extent: 0 @ 0 in: clustered.
	graph addNode: #leaf extent: 10 @ 10 in: inner.
	opaque := graph addNode: #opaque extent: 0 @ 0.
	opaque layout: LmHorizontalLineLayout new.
	graph addNode: #x extent: 10 @ 10 in: opaque.
	self assert: (layout clusteredContainersBelow: graph) asArray equals: {
		clustered.
		inner }
]

{ #category : 'tests' }
LmClusteredLayoutTest >> testOpaqueBoxKeepsTheDrawingOfItsOwnLayout [

	| graph box result |
	graph := self boxGraphWithClusters: true.
	box := graph nodeFor: #b.
	box layout: (LmHorizontalLineLayout new
		 gap: 0;
		 yourself).
	result := graph computeLayout.
	self assert: (result boundsOfModel: #c) equals: (5 @ 5 extent: 20 @ 10).
	self assert: (result boundsOfModel: #d) equals: (25 @ 5 extent: 20 @ 10)
]

{ #category : 'tests' }
LmClusteredLayoutTest >> testPaddingsOfNestedClustersKeepThemClearOfTheOtherLayers [

	| graph b d result |
	graph := LmGraph new.
	graph layout: LmSugiyamaLayout instanceClusters.
	graph addNode: #a extent: 20 @ 10.
	b := graph addNode: #B extent: 0 @ 0.
	b padding: 30.
	d := graph addNode: #D extent: 0 @ 0 in: b.
	d padding: 30.
	graph addNode: #c extent: 20 @ 10 in: d.
	graph addNode: #f extent: 20 @ 10.
	graph addEdgeFromModel: #a toModel: #c.
	graph addEdgeFromModel: #c toModel: #f.
	result := graph computeLayout.
	self assert: (result absoluteBoundsOfModel: #B) top >= (result absoluteBoundsOfModel: #a) bottom.
	self assert: (result absoluteBoundsOfModel: #B) bottom <= (result absoluteBoundsOfModel: #f) top
]

{ #category : 'tests - routing' }
LmClusteredLayoutTest >> testPolylineRouteOfAnEdgeIntoAClusterFollowsItsWaypoints [

	| graph result edge points |
	graph := self boxGraphWithClusters: true.
	graph router: LmPolylineRouter new.
	edge := graph addEdgeFromModel: #a toModel: #d.
	result := graph computeLayout.
	points := result absolutePointsOf: edge.
	self assert: (points copyFrom: 2 to: points size - 1) asArray equals: (result absoluteWaypointsOf: edge) asArray
]

{ #category : 'tests - routing' }
LmClusteredLayoutTest >> testPolylineRouteOfAnEdgeIntoAClusterLeavesItsSourceAndReachesItsTarget [

	| graph result edge points |
	graph := self boxGraphWithClusters: true.
	graph router: LmPolylineRouter new.
	edge := graph addEdgeFromModel: #a toModel: #d.
	result := graph computeLayout.
	points := result absolutePointsOf: edge.
	self assert: points first y equals: (result absoluteBoundsOfModel: #a) bottom.
	self assert: points last y equals: (result absoluteBoundsOfModel: #d) top
]

{ #category : 'tests' }
LmClusteredLayoutTest >> testSiblingClustersDoNotOverlapInTheDrawing [

	| result |
	result := self twoBoxesGraph computeLayout.
	self deny: ((result absoluteBoundsOfModel: #B) intersects: (result absoluteBoundsOfModel: #D))
]

{ #category : 'tests - layering' }
LmClusteredLayoutTest >> testSiblingClustersTakeOneOrderInEveryLayer [

	| graph layering byModel |
	graph := self twoBoxesGraph.
	graph addNode: #c3 extent: 20 @ 10 in: (graph nodeFor: #B).
	graph addNode: #d3 extent: 20 @ 10 in: (graph nodeFor: #D).
	graph addEdgeFromModel: #c1 toModel: #c3.
	graph addEdgeFromModel: #d1 toModel: #d3.
	layering := self
		            layeringOf: graph
		            layers: #( #( #a 1 ) #( #b 1 ) #( #c1 2 ) #( #c2 2 ) #( #d1 2 ) #( #d2 2 ) #( #c3 3 ) #( #d3 3 ) )
		            connections: #( #( #a #c1 ) #( #a #d2 ) #( #b #d1 ) #( #b #c2 ) #( #c1 #c3 ) #( #d1 #d3 ) ).
	byModel := [ :model | layering level nodes detect: [ :each | each model = model ] ].
	layering layerAt: 2 put: (#( #c1 #c2 #d1 #d2 ) collect: byModel).
	layering layerAt: 3 put: (#( #d3 #c3 ) collect: byModel).
	layering settleClusterOrder.
	self assert: (self modelsOf: (layering layers at: 2)) equals: #( #c1 #c2 #d1 #d2 ).
	self assert: (self modelsOf: (layering layers at: 3)) equals: #( #c3 #d3 )
]

{ #category : 'tests - layering' }
LmClusteredLayoutTest >> testVerticesOfDifferentClustersKeepTheirOrder [

	| layering byModel |
	layering := self twoBoxesLayering.
	byModel := [ :model | layering level nodes detect: [ :each | each model = model ] ].
	self assert: (layering keepsOrderOf: (byModel value: #c2) and: (byModel value: #d1)).
	self deny: (layering keepsOrderOf: (byModel value: #c1) and: (byModel value: #c2))
]

{ #category : 'tests' }
LmClusteredLayoutTest >> testWithoutClustersAnEdgeIntoABoxDoesNotChangeTheLayers [

	| result |
	result := (self boxGraphWithClusters: false) computeLayout.
	self assert: (result absoluteBoundsOfModel: #c) top < (result absoluteBoundsOfModel: #a) bottom
]

{ #category : 'tests' }
LmClusteredLayoutTest >> testWithoutClustersThereIsNoCluster [

	| graph |
	graph := self boxGraphWithClusters: false.
	self assert: (graph layout clusteredContainersBelow: graph) isEmpty
]

{ #category : 'private' }
LmClusteredLayoutTest >> twoBoxesGraph [
	"Two nodes a and b above two boxes B (c1, c2) and D (d1, d2), with crossing edges a->c1, a->d2, b->d1, b->c2: crossing reduction alone would interleave the members of B and D."

	| graph |
	graph := LmGraph new.
	graph layout: LmSugiyamaLayout instanceClusters.
	#( #a #b ) do: [ :each | graph addNode: each extent: 20 @ 10 ].
	#( #( #B #( #c1 #c2 ) ) #( #D #( #d1 #d2 ) ) ) do: [ :each |
		| box |
		box := graph addNode: each first extent: 0 @ 0.
		box padding: 5.
		each last do: [ :member | graph addNode: member extent: 20 @ 10 in: box ] ].
	#( #( #a #c1 ) #( #a #d2 ) #( #b #d1 ) #( #b #c2 ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	^ graph
]

{ #category : 'private' }
LmClusteredLayoutTest >> twoBoxesLayering [

	^ self
		  layeringOf: self twoBoxesGraph
		  layers: #( #( #a 1 ) #( #b 1 ) #( #c1 2 ) #( #c2 2 ) #( #d1 2 ) #( #d2 2 ) )
		  connections: #( #( #a #c1 ) #( #a #d2 ) #( #b #d1 ) #( #b #c2 ) )
]
