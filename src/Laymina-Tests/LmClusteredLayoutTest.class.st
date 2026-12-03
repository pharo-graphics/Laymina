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

{ #category : 'tests' }
LmClusteredLayoutTest >> testMemberBoundsAreRelativeToTheirCluster [

	| result box |
	result := (self boxGraphWithClusters: true) computeLayout.
	box := result absoluteBoundsOfModel: #b.
	self assert: (result boundsOfModel: #c) equals: ((result absoluteBoundsOfModel: #c) translateBy: box origin negated)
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
