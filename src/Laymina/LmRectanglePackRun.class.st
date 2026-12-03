"
I am one packing of the nodes of an `LmLevel` for `LmRectanglePackLayout`: I hold the free spaces left between the nodes packed so far and put each next node in the best of them.

```
   +------+-----------+       free spaces left after packing
   |  A   |  free 1   |       A and B; the next node goes in
   +------+---+-------+       the free space keeping the whole
   |  B       | free 2|       closest to the aspect ratio
   +----------+-------+
```

## Examples

```
LmRectanglePackLayout exampleWide
```

## Design Rationale

- **Free spaces are maximal rectangles** (the MaxRects method): each free space is as large as possible, so two free spaces may overlap. A node fits in a free space when it fits in that rectangle, which a list of disjoint pieces could not tell.
- **The cost of a free space** is the width of the smallest rectangle of the aspect ratio that encloses the packing once the node is put at its top-left corner; among equal widths, the space nearer the origin wins. Keeping that rectangle small keeps the packing tight and of the wanted shape.

## Usage

1. `LmRectanglePackLayout>>place:` creates me with `on:gap:aspectRatio:` and asks my `placement`.
2. I am used once and dropped.

## Implementation Notes

1. **Room** (`roomForAllNodes`): the first free space is wide and high enough for all the nodes in a single row or column, so every node always finds a space.
2. **Order** (`nodesLargestFirst`): by decreasing half perimeter, equal nodes in level order.
3. **Choice** (`bestSpaceFor:`): among the free spaces where the node and the gap on its right and below fit, the one of lowest `costOf:`.
4. **Update** (`removeFromFreeSpaces:`): each free space the new box overlaps is replaced by its largest parts left, right, above and below the box (`partsOf:outside:`). A new part lies inside the space it comes from, so it cannot hold an untouched space: only the new parts inside another space are dropped. Checking every pair instead made 1,000 nodes take 30 s.

Costs: for each node, a pass over the free spaces, and a check of the new parts against the free spaces.

## Invariants and Assumptions

- Free spaces never overlap a packed box, and none lies inside another.
"
Class {
	#name : 'LmRectanglePackRun',
	#superclass : 'Object',
	#instVars : [
		'level',
		'gap',
		'aspectRatio',
		'placement',
		'bounds',
		'freeSpaces',
		'room'
	],
	#category : 'Laymina-Layouts-Packing',
	#package : 'Laymina',
	#tag : 'Layouts-Packing'
}

{ #category : 'instance creation' }
LmRectanglePackRun class >> on: aLevel gap: aNumber aspectRatio: aRatio [
	"Answer a run packing the nodes of aLevel with aNumber between them, towards a rectangle aRatio times as wide as high."

	^ self new setLevel: aLevel gap: aNumber aspectRatio: aRatio
]

{ #category : 'private' }
LmRectanglePackRun >> bestSpaceFor: anExtent [
	"Answer the free space, large enough for anExtent, where a box put at its top-left corner gives the lowest cost; the first one among equals."

	^ (freeSpaces select: [ :each | anExtent x <= each width and: [ anExtent y <= each height ] ]) detectMin: [ :each |
		  self costOf: (each origin extent: anExtent) ]
]

{ #category : 'private' }
LmRectanglePackRun >> boxExtentOf: aNode [
	"Answer the room aNode takes: its extent and the gap on its right and below."

	^ (level extentOf: aNode) + gap
]

{ #category : 'private' }
LmRectanglePackRun >> costOf: aBox [
	"Answer how far the packing goes with aBox added: the width of the smallest rectangle of the aspect ratio enclosing it, then a small part of the box distance to the origin, so that among equal widths the space nearer the top-left corner wins."

	| enclosing |
	enclosing := bounds merge: aBox.
	^ (enclosing width max: enclosing height * aspectRatio) + (aBox origin x + aBox origin y / (room x + room y + 1))
]

{ #category : 'private' }
LmRectanglePackRun >> halfPerimeterOf: aNode [

	| extent |
	extent := level extentOf: aNode.
	^ extent x + extent y
]

{ #category : 'private' }
LmRectanglePackRun >> nodesLargestFirst [
	"Answer the nodes by decreasing half perimeter; equal ones keep their order."

	^ level nodes asArray sort: [ :a :b | (self halfPerimeterOf: a) >= (self halfPerimeterOf: b) ]
]

{ #category : 'private' }
LmRectanglePackRun >> pack: aNode [
	"Put aNode at the top-left corner of the free space where it keeps the packing closest to the aspect ratio, and take its box from the free spaces."

	| extent box |
	extent := self boxExtentOf: aNode.
	box := (self bestSpaceFor: extent) origin extent: extent.
	placement at: aNode put: box origin.
	bounds := bounds merge: box.
	self removeFromFreeSpaces: box
]

{ #category : 'private' }
LmRectanglePackRun >> partsOf: aSpace outside: aBox [
	"Answer the largest rectangles of aSpace that aBox does not cover: the parts on its left, right, top and bottom, which may overlap each other."

	| parts |
	parts := OrderedCollection new.
	aSpace left < aBox left ifTrue: [ parts add: (aSpace origin corner: aBox left @ aSpace bottom) ].
	aBox right < aSpace right ifTrue: [ parts add: (aBox right @ aSpace top corner: aSpace corner) ].
	aSpace top < aBox top ifTrue: [ parts add: (aSpace origin corner: aSpace right @ aBox top) ].
	aBox bottom < aSpace bottom ifTrue: [ parts add: (aSpace left @ aBox bottom corner: aSpace corner) ].
	^ parts
]

{ #category : 'running' }
LmRectanglePackRun >> placement [
	"Pack the nodes, largest first, and answer their placement."

	placement := LmPlacement on: level.
	bounds := 0 @ 0 corner: 0 @ 0.
	room := self roomForAllNodes.
	freeSpaces := OrderedCollection with: (0 @ 0 extent: room).
	self nodesLargestFirst do: [ :each | self pack: each ].
	^ placement
]

{ #category : 'private' }
LmRectanglePackRun >> removeFromFreeSpaces: aBox [
	"Replace each free space aBox overlaps by the largest free spaces around aBox. A new part lies inside the space it comes from, so no untouched space is inside it; only the new parts inside another space are dropped."

	| kept parts |
	kept := OrderedCollection new.
	parts := OrderedCollection new.
	freeSpaces do: [ :each |
		(each intersects: aBox)
			ifTrue: [ parts addAll: ((self partsOf: each outside: aBox) reject: [ :part | parts includes: part ]) ]
			ifFalse: [ kept add: each ] ].
	freeSpaces := kept , (parts reject: [ :each |
		               (kept anySatisfy: [ :space | space containsRect: each ]) or: [
			               parts anySatisfy: [ :other | other ~= each and: [ other containsRect: each ] ] ] ])
]

{ #category : 'private' }
LmRectanglePackRun >> roomForAllNodes [
	"Answer an extent where all the nodes fit, even in a single row or column."

	^ level nodes inject: 0 @ 0 into: [ :sum :each | sum + (self boxExtentOf: each) ]
]

{ #category : 'initialization' }
LmRectanglePackRun >> setLevel: aLevel gap: aNumber aspectRatio: aRatio [

	level := aLevel.
	gap := aNumber.
	aspectRatio := aRatio
]
