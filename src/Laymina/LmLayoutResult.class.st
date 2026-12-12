"
I am the outcome of laying out an `LmGraph`: the bounds of every node, relative to its parent, the route of every edge, and the extent of the whole graph. Absolute bounds are computed on demand.

Query me by node or by model: `boundsOf:`, `boundsOfModel:`, `absoluteBoundsOf:`, `absoluteBoundsOfModel:`, `routeOf:`, `absolutePointsOf:`. An edge hidden by a layout has no route (`showsEdge:` answers false). `metrics` measures the drawing I describe (`LmLayoutMetrics`: crossings, bends, edge length, area).

```
   node bounds relative to the parent      absolute on demand
   B: 50 @ 0 extent 100 @ 80               B: 50 @ 0
   c: 10 @ 10 (inside B)                   c: 60 @ 10 (50 + 10)
   routes in the deepest common container, extent of the graph
```

## Examples

```
LmLayoutResult exampleBoundsOfModels
```

## Design Rationale

- I am separate from the graph: a graph can be laid out twice, with two layouts, and the results compared; tests compare plain values; a toolkit can animate from one result to the next.
- Relative bounds match nested toolkit elements; absolute bounds and points are derived, never stored, so they cannot disagree.
- Waypoints given by layouts are kept for the router (`absoluteWaypointsOf:`).

## Usage

1. `LmLayoutEngine` creates me with `on:` and fills me through the `private - filling` messages.
2. Users and adapters such as `LmBlocGraphBuilder` read me.

Once answered by `LmGraph>>computeLayout` I am not changed anymore.
"
Class {
	#name : 'LmLayoutResult',
	#superclass : 'Object',
	#instVars : [
		'graph',
		'relativeBounds',
		'routes',
		'extent',
		'waypoints',
		'tilings',
		'nodeIndex',
		'arcs',
		'circles'
	],
	#category : 'Laymina-Result',
	#package : 'Laymina',
	#tag : 'Result'
}

{ #category : 'examples' }
LmLayoutResult class >> exampleBoundsOfModels [
	"Inspect the bounds of each class of a laid out class hierarchy, keyed by class."

	<example>
	| result |
	result := self instanceCollectionHierarchy.
	^ (result graph nodes collect: [ :each | each model -> (result absoluteBoundsOf: each) ]) asDictionary inspect
]

{ #category : 'instances' }
LmLayoutResult class >> instanceCollectionHierarchy [
	"The result of laying out a small class hierarchy as a tree."

	<sampleInstance>
	^ LmGraph instanceCollectionHierarchy computeLayout
]

{ #category : 'instance creation' }
LmLayoutResult class >> on: aGraph [
	"Answer an empty result for aGraph; LmLayoutEngine fills it."

	^ self new setGraph: aGraph
]

{ #category : 'accessing' }
LmLayoutResult >> absoluteBoundsOf: aNode [
	"Answer the bounds of aNode in the coordinates of the graph."

	^ (relativeBounds at: aNode) translateBy: (self originOf: aNode parent)
]

{ #category : 'accessing' }
LmLayoutResult >> absoluteBoundsOfModel: aModel [

	^ self absoluteBoundsOf: (graph nodeFor: aModel)
]

{ #category : 'accessing' }
LmLayoutResult >> absolutePointsOf: anEdge [
	"Answer the points of the route of anEdge in graph coordinates."

	| route origin |
	route := self routeOf: anEdge.
	origin := self originOf: route container.
	^ route points collect: [ :each | each + origin ]
]

{ #category : 'accessing' }
LmLayoutResult >> absoluteWaypointsOf: anEdge [
	"Answer the routing hints the layout gave for anEdge, in graph coordinates."

	| origin |
	origin := self originOf: anEdge source parent.
	^ (waypoints at: anEdge ifAbsent: [ ^ #(  ) ]) collect: [ :each | each + origin ]
]

{ #category : 'accessing' }
LmLayoutResult >> arcOf: aNode [
	"Answer the ring sector aNode is drawn as (LmArc, in the coordinates of the graph), when a layout placed it so (a sunburst), or nil when it is a box."

	^ arcs ifNotNil: [ arcs at: aNode ifAbsent: [ nil ] ]
]

{ #category : 'accessing' }
LmLayoutResult >> bounds [

	^ 0 @ 0 extent: extent
]

{ #category : 'accessing' }
LmLayoutResult >> boundsOf: aNode [
	"Answer the bounds of aNode in the coordinates of its parent."

	^ relativeBounds at: aNode
]

{ #category : 'accessing' }
LmLayoutResult >> boundsOfModel: aModel [

	^ self boundsOf: (graph nodeFor: aModel)
]

{ #category : 'private' }
LmLayoutResult >> depthOf: aNode [
	"Answer how many nodes hold aNode: 0 for a node of the graph itself."

	| depth parent |
	depth := 0.
	parent := aNode parent.
	[ relativeBounds includesKey: parent ] whileTrue: [
		depth := depth + 1.
		parent := parent parent ].
	^ depth
]

{ #category : 'stability' }
LmLayoutResult >> displacementFrom: aResult [
	"Answer the mean distance between the centers of the nodes kept since aResult, there and here, in absolute coordinates; 0 when no node is kept. Measures how stable a layout from aResult is."

	| models |
	models := self keptModelsFrom: aResult.
	models ifEmpty: [ ^ 0 ].
	^ (models
		   inject: 0
		   into: [ :sum :each |
		   sum + ((self absoluteBoundsOfModel: each) center distanceTo: (aResult absoluteBoundsOfModel: each) center) ]) / models size
]

{ #category : 'private' }
LmLayoutResult >> encloseRoutes [
	"Grow my extent to hold the drawing of the routes of the graph itself (loops reach beyond their node, and may go above or left of the top-level nodes), moving the top-level nodes, those routes and the waypoints between top-level nodes when the drawing starts above or left of 0 @ 0, so that everything drawn lies between 0 @ 0 and my extent."

	| box shift |
	box := 0 @ 0 extent: extent.
	routes do: [ :each | each container isGraph ifTrue: [ box := box merge: each bounds ] ].
	shift := box origin negated max: 0 @ 0.
	extent := box extent.
	shift isZero ifTrue: [ ^ self ].
	relativeBounds keysAndValuesDo: [ :node :bounds |
		node parent isGraph ifTrue: [ relativeBounds at: node put: (bounds translateBy: shift) ] ].
	routes keysAndValuesDo: [ :edge :route | route container isGraph ifTrue: [ routes at: edge put: (route translatedBy: shift) ] ].
	waypoints keysAndValuesDo: [ :edge :points |
		edge source parent isGraph ifTrue: [ waypoints at: edge put: (points collect: [ :each | each + shift ]) ] ]
]

{ #category : 'accessing' }
LmLayoutResult >> extent [

	^ extent
]

{ #category : 'accessing' }
LmLayoutResult >> graph [

	^ graph
]

{ #category : 'accessing' }
LmLayoutResult >> isCircle: aNode [
	"Answer whether aNode is drawn as the circle inscribed in its bounds instead of a box."

	^ circles isNotNil and: [ circles includes: aNode ]
]

{ #category : 'stability' }
LmLayoutResult >> keptModelsFrom: aResult [
	"Answer the models of the nodes of my graph that aResult also has, in depth-first order of my graph."

	| models todo |
	models := OrderedCollection new.
	todo := OrderedCollection withAll: graph children.
	[ todo isEmpty ] whileFalse: [
		| node |
		node := todo removeFirst.
		(node model isNotNil and: [ aResult graph includesModel: node model ]) ifTrue: [ models add: node model ].
		todo addAll: node children ].
	^ models
]

{ #category : 'measuring' }
LmLayoutResult >> metrics [
	"Answer the measures of the drawing I describe (crossings, bends, edge length, area), to compare layouts and their parameters."

	^ LmLayoutMetrics of: self
]

{ #category : 'searching' }
LmLayoutResult >> nodeAt: aPoint ifNone: aBlock [
	"Answer the innermost node whose shape holds aPoint (in the coordinates of the graph), or the value of aBlock when there is none."

	^ (self nodesAt: aPoint) ifEmpty: aBlock ifNotEmpty: [ :nodes | nodes last ]
]

{ #category : 'private' }
LmLayoutResult >> nodeIndex [
	"Answer an R-tree of my nodes at their absolute bounds, built on first use and dropped when a node moves (setBounds:of:). Nodes are added outer ones first, so a nested node is on top of its parent."

	^ nodeIndex ifNil: [
		  | index |
		  index := CTRTree new.
		  (relativeBounds keys asArray sort: [ :a :b | (self depthOf: a) <= (self depthOf: b) ]) do: [ :each |
			  index add: each bounds: (self absoluteBoundsOf: each) ].
		  nodeIndex := index ]
]

{ #category : 'searching' }
LmLayoutResult >> nodesAt: aPoint [
	"Answer the nodes whose shape holds aPoint (in the coordinates of the graph), borders included, outer nodes first: the last one is the innermost, the one a click on aPoint is meant for. A node drawn as a ring sector (arcOf:) holds the points of its sector only, not of its whole bounds."

	^ (self nodeIndex valuesAtPoint: aPoint) select: [ :each | self shapeOf: each includes: aPoint ]
]

{ #category : 'searching' }
LmLayoutResult >> nodesIn: aRectangle [
	"Answer the nodes whose absolute bounds share at least a point with aRectangle (in the coordinates of the graph), outer nodes first: the nodes to show when aRectangle is the visible area."

	^ self nodeIndex valuesIn: aRectangle
]

{ #category : 'stability' }
LmLayoutResult >> orderChangesFrom: aResult [
	"Answer how many pairs of nodes kept since aResult and sharing a parent changed their left-right or top-down order (centers more than 1 apart counting as an order). Measures how stable a layout from aResult is."

	| models count |
	models := self keptModelsFrom: aResult.
	count := 0.
	models doWithIndex: [ :a :i |
		i + 1 to: models size do: [ :j |
			| b |
			b := models at: j.
			(graph nodeFor: a) parent == (graph nodeFor: b) parent ifTrue: [
				| old new |
				old := (aResult absoluteBoundsOfModel: b) center - (aResult absoluteBoundsOfModel: a) center.
				new := (self absoluteBoundsOfModel: b) center - (self absoluteBoundsOfModel: a) center.
				((self sign: old x) * (self sign: new x) < 0 or: [ (self sign: old y) * (self sign: new y) < 0 ]) ifTrue: [
					count := count + 1 ] ] ] ].
	^ count
]

{ #category : 'accessing' }
LmLayoutResult >> originOf: aContainer [
	"Answer the absolute position of the top-left corner of aContainer (the graph or a node)."

	^ aContainer isGraph
		  ifTrue: [ 0 @ 0 ]
		  ifFalse: [ (self absoluteBoundsOf: aContainer) origin ]
]

{ #category : 'accessing' }
LmLayoutResult >> routeOf: anEdge [

	^ routes at: anEdge
]

{ #category : 'enumerating' }
LmLayoutResult >> routesDo: aBlock [
	"Evaluate aBlock with the route of each shown edge, in the order of the edges of the graph."

	graph edges do: [ :each | routes at: each ifPresent: aBlock ]
]

{ #category : 'private - filling' }
LmLayoutResult >> setArc: anArc of: aNode [
	"Remember that aNode is drawn as anArc, a ring sector in the coordinates of the graph; its bounds are set apart (setBounds:of:), around anArc."

	arcs ifNil: [ arcs := IdentityDictionary new ].
	arcs at: aNode put: anArc
]

{ #category : 'private - filling' }
LmLayoutResult >> setBounds: aRectangle of: aNode [

	nodeIndex := nil.
	relativeBounds at: aNode put: aRectangle
]

{ #category : 'building' }
LmLayoutResult >> setCircle: aNode [
	"Remember that aNode is drawn as the circle inscribed in its bounds (a circle packing placed it)."

	circles ifNil: [ circles := IdentitySet new ].
	circles add: aNode
]

{ #category : 'private - filling' }
LmLayoutResult >> setExtent: aPoint [

	extent := aPoint
]

{ #category : 'initialization' }
LmLayoutResult >> setGraph: aGraph [

	graph := aGraph.
	relativeBounds := IdentityDictionary new.
	waypoints := IdentityDictionary new.
	routes := IdentityDictionary new.
	tilings := IdentityDictionary new.
	extent := 0 @ 0
]

{ #category : 'private - filling' }
LmLayoutResult >> setRoute: anEdgeRoute [

	routes at: anEdgeRoute edge put: anEdgeRoute
]

{ #category : 'private - filling' }
LmLayoutResult >> setTiling: aCollectionOfRows of: aContainer [
	"Remember how a treemap tiled the children of aContainer: in rows, each an Array of #row (side by side, across the top of the free part) or #column (stacked, along its left side) and the nodes of the row in order (LmTreeMapRun). A later layout from me keeps them (#resquarify)."

	tilings at: aContainer put: aCollectionOfRows asArray
]

{ #category : 'private - filling' }
LmLayoutResult >> setWaypoints: aSequence of: anEdge [

	aSequence ifNotEmpty: [ waypoints at: anEdge put: aSequence ]
]

{ #category : 'private' }
LmLayoutResult >> shapeOf: aNode includes: aPoint [
	"Answer whether aPoint (in the coordinates of the graph) lies in the shape aNode is drawn as: its ring sector, its circle, or else its bounds, which the caller already checked."

	| bounds |
	(self arcOf: aNode) ifNotNil: [ :arc | ^ arc containsPoint: aPoint ].
	(self isCircle: aNode) ifFalse: [ ^ true ].
	bounds := self absoluteBoundsOf: aNode.
	^ (aPoint distanceTo: bounds floatCenter) <= ((bounds width min: bounds height) / 2)
]

{ #category : 'testing' }
LmLayoutResult >> showsEdge: anEdge [
	"Answer whether anEdge is drawn: it has a route unless the layout of a container holding both its ends does not show edges (LmLayout>>showsEdges)."

	^ routes includesKey: anEdge
]

{ #category : 'stability' }
LmLayoutResult >> sign: aNumber [
	"Answer -1, 0 or 1; differences up to 1 count as 0."

	aNumber > 1 ifTrue: [ ^ 1 ].
	aNumber < -1 ifTrue: [ ^ -1 ].
	^ 0
]

{ #category : 'accessing' }
LmLayoutResult >> tilingOf: aContainer [
	"Answer the rows a treemap tiled the children of aContainer in (see setTiling:of:), or nil when it did not tile them in rows."

	^ tilings ifNotNil: [ tilings at: aContainer ifAbsent: [ nil ] ]
]
