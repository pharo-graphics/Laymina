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
		'edgesByContainer'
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
	"Lay out aGraph bottom-up, route its edges and answer an LmLayoutResult."

	graph := aGraph.
	result := LmLayoutResult on: aGraph.
	self groupSiblingEdges.
	result setExtent: (self layOut: aGraph).
	self routeEdges.
	^ result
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
LmLayoutEngine >> layOut: aContainer [
	"Lay out the children of aContainer, after their own children, and answer the extent of aContainer."

	| extents level placement bounds padding |
	extents := IdentityDictionary new.
	aContainer children do: [ :each |
		extents at: each put: (each isLeaf
			 ifTrue: [ each extent ]
			 ifFalse: [ self layOut: each ]) ].
	level := LmLevel nodes: aContainer children extents: extents edges: (edgesByContainer at: aContainer ifAbsent: [ #(  ) ]).
	placement := level isEmpty
		             ifTrue: [ LmPlacement on: level ]
		             ifFalse: [ aContainer effectiveLayout place: level ].
	bounds := placement bounds.
	padding := aContainer padding.
	placement translateBy: padding @ padding - bounds origin.
	aContainer children do: [ :each | result setBounds: (placement boundsOf: each) of: each ].
	level edges do: [ :each | result setWaypoints: (placement waypointsOf: each) of: each ].
	^ self extentOf: aContainer around: bounds extent + (2 * padding)
]

{ #category : 'private' }
LmLayoutEngine >> routeEdges [
	"Ask the router of the graph for the absolute points of every edge, then store each route in the coordinates of the deepest container holding both ends."

	| points |
	points := graph router routeEdges: graph edges in: result.
	graph edges do: [ :each |
		| container origin |
		container := each source commonContainerWith: each target.
		origin := result originOf: container.
		result setRoute: (LmEdgeRoute edge: each points: ((points at: each) collect: [ :point | point - origin ]) container: container) ]
]
