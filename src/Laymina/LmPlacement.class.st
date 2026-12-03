"
I am what a layout algorithm answers for an `LmLevel`: the top-left position of each node, optionally another extent than its own for a node the layout stretches, and, optionally, waypoints for edges (points an edge should pass through, such as the bends of a layered layout).

```
   node      position (top-left)   extent        waypoints of edges
   a         0 @ 0                 its own       a -> c: (25 @ 40)
   b         40 @ 0                its own       [a]   [b]
   c         10 @ 80               stretched      .         . = waypoint
                                                 [c]
```

## Examples

```
LmPlacement exampleDiagonalBounds
```

## Design Rationale

- Positions may use any origin: `LmLayoutEngine` translates the placement so that its `bounds` start at the padding of the container. Layouts therefore never care about where their level ends up.
- **Extents are given only when they change.** A node keeps the extent of the level unless the layout gives it another one (`at:put:extent:`, used by `LmFlowLayout` to stretch nodes); `boundsOf:`, `centerOf:` and `bounds` then use it, so the engine and the grouping layouts see the stretched node without knowing about stretching.
- Waypoints are hints for the router, kept in the coordinates of the level; an edge without waypoint answers an empty array.

## Usage

1. A layout creates me with `on:` in `place:` and fills me with `at:put:`, `at:put:extent:`, `centerAt:put:` and `waypointsAt:put:`.
2. `LmComponentPacker` and `LmGroupingLayout` merge placements of parts (`translateBy:`, `addAll:`, which also copies the given extents).
3. `LmLayoutEngine>>layOut:` translates me and copies my bounds and waypoints into the `LmLayoutResult`.

I am mutable while a layout fills me and not used afterwards.
"
Class {
	#name : 'LmPlacement',
	#superclass : 'Object',
	#instVars : [
		'level',
		'positions',
		'waypoints',
		'extents'
	],
	#category : 'Laymina-Engine',
	#package : 'Laymina',
	#tag : 'Engine'
}

{ #category : 'examples' }
LmPlacement class >> exampleDiagonalBounds [
	"Inspect the rectangle enclosing a diagonal placement."

	<example>
	^ self instanceDiagonal bounds inspect
]

{ #category : 'instances' }
LmPlacement class >> instanceDiagonal [
	"The nodes of a class hierarchy placed along a diagonal."

	<sampleInstance>
	| level placement |
	level := LmLevel instanceCollectionHierarchy.
	placement := self on: level.
	level nodes doWithIndex: [ :each :index | placement at: each put: index * 30 @ (index * 30) ].
	^ placement
]

{ #category : 'instance creation' }
LmPlacement class >> on: aLevel [
	"Answer an empty placement for the nodes of aLevel."

	^ self new setLevel: aLevel
]

{ #category : 'transforming' }
LmPlacement >> addAll: aPlacement [
	"Copy the positions, the extents given by a layout and the waypoints of aPlacement into me."

	aPlacement positionsDo: [ :node :point | positions at: node put: point ].
	aPlacement givenExtentsDo: [ :node :extent | extents at: node put: extent ].
	aPlacement waypointsDo: [ :edge :points | waypoints at: edge put: points ]
]

{ #category : 'accessing' }
LmPlacement >> at: aNode put: aPoint [
	"Place the top-left corner of aNode at aPoint."

	positions at: aNode put: aPoint
]

{ #category : 'accessing' }
LmPlacement >> at: aNode put: aPoint extent: anExtent [
	"Place the top-left corner of aNode at aPoint with anExtent; a layout stretching aNode gives it another extent than its own, which I then keep."

	positions at: aNode put: aPoint.
	anExtent = (level extentOf: aNode)
		ifTrue: [ extents removeKey: aNode ifAbsent: [ ] ]
		ifFalse: [ extents at: aNode put: anExtent ]
]

{ #category : 'accessing' }
LmPlacement >> bounds [
	"Answer the rectangle enclosing all placed nodes and waypoints."

	| rectangles |
	rectangles := OrderedCollection new.
	positions keysDo: [ :each | rectangles add: (self boundsOf: each) ].
	waypoints do: [ :points | points do: [ :each | rectangles add: (each extent: 0 @ 0) ] ].
	rectangles ifEmpty: [ ^ 0 @ 0 extent: 0 @ 0 ].
	^ Rectangle merging: rectangles
]

{ #category : 'accessing' }
LmPlacement >> boundsOf: aNode [

	^ (positions at: aNode) extent: (self extentOf: aNode)
]

{ #category : 'accessing' }
LmPlacement >> centerAt: aNode put: aPoint [
	"Place the center of aNode at aPoint."

	positions at: aNode put: aPoint - ((self extentOf: aNode) / 2)
]

{ #category : 'accessing' }
LmPlacement >> centerOf: aNode [

	^ (positions at: aNode) + ((self extentOf: aNode) / 2)
]

{ #category : 'accessing' }
LmPlacement >> extentOf: aNode [
	"Answer the extent aNode takes in me: the one a layout gave it, otherwise its own extent in my level."

	^ extents at: aNode ifAbsent: [ level extentOf: aNode ]
]

{ #category : 'enumerating' }
LmPlacement >> givenExtentsDo: aBlock [
	"Evaluate aBlock with each node a layout gave another extent than its own, and that extent."

	extents keysAndValuesDo: aBlock
]

{ #category : 'accessing' }
LmPlacement >> includes: aNode [

	^ positions includesKey: aNode
]

{ #category : 'accessing' }
LmPlacement >> level [

	^ level
]

{ #category : 'accessing' }
LmPlacement >> positionOf: aNode [

	^ positions at: aNode
]

{ #category : 'enumerating' }
LmPlacement >> positionsDo: aBlock [

	positions keysAndValuesDo: aBlock
]

{ #category : 'initialization' }
LmPlacement >> setLevel: aLevel [

	level := aLevel.
	positions := IdentityDictionary new.
	extents := IdentityDictionary new.
	waypoints := IdentityDictionary new
]

{ #category : 'transforming' }
LmPlacement >> translateBy: aPoint [
	"Move every node and waypoint by aPoint."

	positions keysAndValuesDo: [ :node :position | positions at: node put: position + aPoint ].
	waypoints keysAndValuesDo: [ :edge :points | waypoints at: edge put: (points collect: [ :each | each + aPoint ]) ]
]

{ #category : 'accessing' }
LmPlacement >> waypointsAt: anEdge put: aSequence [

	waypoints at: anEdge put: aSequence asArray
]

{ #category : 'enumerating' }
LmPlacement >> waypointsDo: aBlock [

	waypoints keysAndValuesDo: aBlock
]

{ #category : 'accessing' }
LmPlacement >> waypointsOf: anEdge [
	"Answer the points an edge should pass through, from source to target; empty when the layout gives no hint."

	^ waypoints at: anEdge ifAbsent: [ #(  ) ]
]
