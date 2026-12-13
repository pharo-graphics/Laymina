"
I compute the layout of an `LmGraph`: I lay out every container bottom-up with its own layout, size compound nodes around their children, then ask the router of the graph for every edge route. I answer an `LmLayoutResult` and never change the graph.

## Examples

```
LmLayoutEngine exampleNestedPackages
```

## Design Rationale

- Bottom-up: the children of a node are laid out first, so its extent is known when its parent is laid out. Each level gets the edges between siblings only; edges across levels are left to the router, which sees absolute bounds.
- Each placement is translated so that it starts at the padding of its container; positions are stored relative to the parent, and routes in the coordinates of the deepest container holding both ends, so that a toolkit can nest its elements the same way.
- A compound node is at least as big as its own extent.
- **Top-down when a layout sizes its nodes.** A layout answering true to `sizesNodes` (`LmTreeMapLayout`) decides the extent of every node below its container from its own extent: I give it the whole subtree (`layOutTopDown:with:` instead of `layOutBottomUp:with:`) and store the bounds it answers, without laying out the descendants with their own layouts.
- **Clusters.** When the layout of a container answers nested containers as clusters (`LmLayout>>clusteredContainersBelow:`, an `LmSugiyamaLayout` with `clusters` on), I lay out the nodes of the container and of its clusters as one level (`layOutClustered:with:clusters:`): I lay out alone the opaque boxes among them, give the layout an `LmClusteredLevel` with every edge joining two of them, and store the bounds of nodes and clusters of the `LmClusteredPlacement` it answers relative to their parents.

```
   bottom-up (default)            clustered
   container                      container
     +- B: laid out alone           +- B ----+  one level: a, c, d
     |    (c, d)                    |  c, d  |  B drawn around c, d
     +- a                           +- a     |
   then container: a, B           edges a->c count
```

- **Hidden edges.** A layout answering false to `showsEdges` (`LmTreeMapLayout` by default) hides the edges between nodes below its container (`hideEdgesBelow:`): I do not route them, so they have no route in the result. Edges leaving the container are still routed.

## Usage

1. `LmGraph>>computeLayout` creates me and sends `computeLayoutOf:`.
2. I keep state for that one computation only; a new computation uses a new engine.
"
Class {
	#name : 'LmLayoutEngine',
	#superclass : 'Object',
	#instVars : [
		'graph',
		'result',
		'edgesByContainer',
		'hiddenEdges',
		'previous'
	],
	#category : 'Laymina-Engine',
	#package : 'Laymina',
	#tag : 'Engine'
}

{ #category : 'examples' }
LmLayoutEngine class >> exampleNestedPackages [
	"Inspect what the engine computes for packages holding classes."

	<example>
	^ (self instanceDefault computeLayoutOf: LmGraph instanceNestedPackages) inspect
]

{ #category : 'instances' }
LmLayoutEngine class >> instanceDefault [

	<sampleInstance>
	^ self new
]

{ #category : 'computing' }
LmLayoutEngine >> computeLayoutOf: aGraph [
	"Lay out aGraph bottom-up, route its edges, make the extent hold the routes too (loops reach beyond their node) and answer an LmLayoutResult."

	graph := aGraph.
	result := LmLayoutResult on: aGraph.
	hiddenEdges := IdentitySet new.
	self groupSiblingEdges.
	result setExtent: (self layOut: aGraph).
	self routeEdges.
	result encloseRoutes.
	^ result
]

{ #category : 'computing' }
LmLayoutEngine >> computeLayoutOf: aGraph from: aResult [
	"Lay out aGraph as computeLayoutOf: does, keeping the nodes it shares with the graph of aResult (same model, same parent model) close to where aResult put them, as far as each layout can; aResult nil lays out from scratch."

	previous := aResult.
	^ self computeLayoutOf: aGraph
]

{ #category : 'private' }
LmLayoutEngine >> edgesJoining: aCollection [
	"Answer the edges of the graph whose two ends are in aCollection."

	| nodes |
	nodes := aCollection asIdentitySet.
	^ graph edges select: [ :each | (nodes includes: each source) and: [ nodes includes: each target ] ]
]

{ #category : 'private' }
LmLayoutEngine >> extentOf: aContainer around: aPoint [

	^ aContainer isGraph
		  ifTrue: [ aPoint ]
		  ifFalse: [ aPoint max: aContainer extent ]
]

{ #category : 'private' }
LmLayoutEngine >> groupSiblingEdges [
	"Index the edges joining two children of the same container, by container. The other edges cross levels: only the router sees them."

	edgesByContainer := IdentityDictionary new.
	graph edges do: [ :each |
		each source parent == each target parent ifTrue: [
			(edgesByContainer at: each source parent ifAbsentPut: [ OrderedCollection new ]) add: each ] ]
]

{ #category : 'private' }
LmLayoutEngine >> hideEdgesBelow: aContainer [
	"Leave out of the routing the edges whose both ends lie below aContainer."

	hiddenEdges addAll: (graph edges select: [ :each |
		 (each source parent includesAncestor: aContainer) and: [ each target parent includesAncestor: aContainer ] ])
]

{ #category : 'private' }
LmLayoutEngine >> isSameParent: anOldContainer as: aContainer [
	"Answer whether anOldContainer, of the previous graph, stands for aContainer: both graphs, or nodes of the same model."

	aContainer isGraph ifTrue: [ ^ anOldContainer isGraph ].
	^ anOldContainer isGraph not and: [ anOldContainer model = aContainer model ]
]

{ #category : 'private' }
LmLayoutEngine >> layOut: aContainer [
	"Lay out what aContainer holds and answer its extent: bottom-up, or top-down when its layout sizes the nodes it places, or as one drawing with the nested containers its layout takes as clusters. When its layout does not show edges, the edges below aContainer get no route."

	| layout clusters |
	layout := aContainer effectiveLayout.
	layout showsEdges ifFalse: [ self hideEdgesBelow: aContainer ].
	layout sizesNodes ifTrue: [ ^ self layOutTopDown: aContainer with: layout ].
	clusters := layout clusteredContainersBelow: aContainer.
	^ clusters
		  ifEmpty: [ self layOutBottomUp: aContainer with: layout ]
		  ifNotEmpty: [ self layOutClustered: aContainer with: layout clusters: clusters ]
]

{ #category : 'private' }
LmLayoutEngine >> layOutBottomUp: aContainer with: aLayout [
	"Lay out the children of aContainer with aLayout, after their own children, and answer the extent of aContainer: the content bounds aLayout answers for its placement, with the padding around. aLayout sees only the edges it uses; the others get no waypoints and are routed directly. From a previous result, the level carries the previous centers and holds the children in their previous order (previousOrderOf:centers:). When aLayout draws nodes as circles, the result knows the children are circles."

	| extents centers level placement bounds padding |
	extents := IdentityDictionary new.
	aContainer children do: [ :each |
		extents at: each put: (each isLeaf
			 ifTrue: [ each extent ]
			 ifFalse: [ self layOut: each ]) ].
	centers := self previousCentersOf: aContainer.
	level := LmLevel
		         nodes: (self previousOrderOf: aContainer centers: centers)
		         extents: extents
		         edges: (aLayout usedEdgesOf: (edgesByContainer at: aContainer ifAbsent: [ #(  ) ])).
	level setPreviousCenters: centers.
	placement := level isEmpty
		             ifTrue: [ LmPlacement on: level ]
		             ifFalse: [ aLayout place: level ].
	bounds := aLayout contentBoundsOf: placement.
	padding := aContainer padding.
	placement translateBy: padding @ padding - bounds origin.
	aContainer children do: [ :each | result setBounds: (placement boundsOf: each) of: each ].
	aLayout drawsNodesAsCircles ifTrue: [ aContainer children do: [ :each | result setCircle: each ] ].
	level edges do: [ :each | result setWaypoints: (placement waypointsOf: each) of: each ].
	^ self extentOf: aContainer around: bounds extent + (2 * padding)
]

{ #category : 'private' }
LmLayoutEngine >> layOutClustered: aContainer with: aLayout clusters: aCollection [
	"Lay out with aLayout, as one level, the nodes held by aContainer and by the clusters of aCollection (nested containers, parents first); answer the extent of aContainer. Opaque boxes among them are laid out alone first."

	| members extents level placement bounds padding |
	members := self membersOf: aContainer clusters: aCollection.
	extents := IdentityDictionary new.
	members do: [ :each |
		extents at: each put: (each isLeaf
			 ifTrue: [ each extent ]
			 ifFalse: [ self layOut: each ]) ].
	level := LmClusteredLevel
		         container: aContainer
		         clusters: aCollection
		         level: (LmLevel nodes: members extents: extents edges: (aLayout usedEdgesOf: (self edgesJoining: members))).
	placement := aLayout placeClustered: level.
	bounds := placement bounds.
	padding := aContainer padding.
	placement translateBy: padding @ padding - bounds origin.
	aCollection , members do: [ :each |
		result
			setBounds: ((placement boundsOf: each) translateBy: (self originOf: each parent in: placement container: aContainer) negated)
			of: each ].
	level level edges do: [ :each |
		| origin |
		origin := self originOf: each source parent in: placement container: aContainer.
		result setWaypoints: ((placement waypointsOf: each) collect: [ :point | point - origin ]) of: each ].
	^ self extentOf: aContainer around: bounds extent + (2 * padding)
]

{ #category : 'private' }
LmLayoutEngine >> layOutTopDown: aContainer with: aLayout [
	"aLayout gives the bounds of every node below aContainer, each relative to its parent, staying close to the previous result if any; answer the extent of aContainer: the extent aLayout laid out and the padding around it. When aLayout draws nodes as circles, the result knows they are circles."

	(aLayout boundsOfDescendantsOf: aContainer from: previous into: result) keysAndValuesDo: [ :node :bounds |
		result setBounds: bounds of: node.
		aLayout drawsNodesAsCircles ifTrue: [ result setCircle: node ] ].
	^ self extentOf: aContainer around: aLayout laidOutExtent + (2 * aContainer padding)
]

{ #category : 'private' }
LmLayoutEngine >> membersOf: aContainer clusters: aCollection [
	"Answer the children of aContainer and of the clusters of aCollection that are not clusters themselves, in that order."

	| clusterSet |
	clusterSet := aCollection asIdentitySet.
	^ { aContainer } , aCollection asArray flatCollect: [ :holder | holder children reject: [ :each | clusterSet includes: each ] ]
]

{ #category : 'private' }
LmLayoutEngine >> originOf: aNode in: aPlacement container: aContainer [
	"Answer the top-left corner of aNode in the coordinates of aContainer, from aPlacement."

	^ aNode == aContainer
		  ifTrue: [ 0 @ 0 ]
		  ifFalse: [ (aPlacement boundsOf: aNode) origin ]
]

{ #category : 'private' }
LmLayoutEngine >> previousCentersOf: aContainer [
	"Answer the centers the previous result gave to the children of aContainer it shares with it (node -> Point, relative to aContainer): those whose model was a node of the same parent model there."

	| centers |
	centers := IdentityDictionary new.
	previous ifNil: [ ^ centers ].
	aContainer children do: [ :each |
		each model ifNotNil: [ :model |
			(previous graph nodeFor: model ifAbsent: [ nil ]) ifNotNil: [ :old |
				(self isSameParent: old parent as: aContainer) ifTrue: [ centers at: each put: (previous boundsOf: old) center ] ] ] ].
	^ centers
]

{ #category : 'private' }
LmLayoutEngine >> previousOrderOf: aContainer centers: aDictionary [
	"Answer the children of aContainer in the order to lay them out from the previous result: those kept (keys of aDictionary) in the order their parent had there, each new child right after the kept child that comes before it in aContainer (new children before any kept one go first). Without kept children, answer them as they are."

	| ranks kept following leading anchor |
	aDictionary ifEmpty: [ ^ aContainer children ].
	ranks := IdentityDictionary new.
	aContainer children do: [ :each |
		(aDictionary includesKey: each) ifTrue: [
			| old |
			old := previous graph nodeFor: each model.
			ranks at: each put: (old parent children indexOf: old) ] ].
	kept := (aContainer children select: [ :each | ranks includesKey: each ]) asArray sort: [ :a :b | (ranks at: a) <= (ranks at: b) ].
	following := IdentityDictionary new.
	leading := OrderedCollection new.
	anchor := nil.
	aContainer children do: [ :each |
		(ranks includesKey: each)
			ifTrue: [ anchor := each ]
			ifFalse: [
			anchor ifNil: [ leading add: each ] ifNotNil: [ (following at: anchor ifAbsentPut: [ OrderedCollection new ]) add: each ] ] ].
	^ Array streamContents: [ :stream |
		  stream nextPutAll: leading.
		  kept do: [ :each |
			  stream nextPut: each.
			  stream nextPutAll: (following at: each ifAbsent: [ #(  ) ]) ] ]
]

{ #category : 'private' }
LmLayoutEngine >> routeEdges [
	"Ask the router of the graph for the absolute points of every shown edge, then store each route in the coordinates of the deepest container holding both ends, curved when the router draws curves."

	| shown points |
	shown := graph edges reject: [ :each | hiddenEdges includes: each ].
	points := graph router routeEdges: shown in: result.
	shown do: [ :each |
		| container origin |
		container := each source commonContainerWith: each target.
		origin := result originOf: container.
		result setRoute:
			((LmEdgeRoute edge: each points: ((points at: each) collect: [ :point | point - origin ]) container: container)
				 curved: graph router drawsCurves;
				 bezier: graph router drawsBezierCurves;
				 yourself) ]
]
