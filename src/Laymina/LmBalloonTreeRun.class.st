"
I compute one placement of an `LmBalloonTreeLayout`: I hold the spanning forest of the level, the radius of the circle enclosing each subtree and the radius of the ring of children of each node.

```
      ( c1  c2 )        radius of the ring of children of p
         \  /           and radius of the circle enclosing
     ( -- p -- )        each subtree, computed from the leaves
         /  \           up, then centers from the root down
      ( c3  c4 )
```

## Examples

```
LmBlocGraphBuilder exampleBalloonTree
```

## Usage

1. `LmBalloonTreeLayout>>place:` creates me with `setLayout:forest:` and sends `placement`, once.
2. I am then thrown away.

## Implementation Notes

1. **Radii, bottom-up** (`computeRadii`): a leaf has the radius of the circle around its box (`ownRadiusOf:`). A child of radius r whose center is on a ring of radius R sees 2 arcsin((r + gap / 2) / R) of it (`angleNeededBy:at:`); when those angles fit in the span of the parent, two neighbors whose sectors are apart cannot overlap, since 2 R sin((a + b) / 2) is never less than R (sin a + sin b). The ring is the smallest radius, at least the own radius of the parent plus the gap plus the radius of each child and at least `minimumRadius`, where the angles fit: a binary search, since the angle needed decreases as the ring grows (`ringRadiusFor:around:span:`). The circle of the subtree then has the radius of the ring plus that of its largest child.
2. **Spans** (`spanForDepth:`): the children of the center (roots) and of a single root take the full circle; the others take the full circle less `parentAngle`.
3. **Placement, top-down** (`place:at:facing:`, `placeChildren:around:ring:facing:`): the children get consecutive sectors of the span, centered on the direction away from the parent, each as wide as its angle plus an equal share of the slack, and are put in the middle of their sector on the ring.
"
Class {
	#name : 'LmBalloonTreeRun',
	#superclass : 'Object',
	#instVars : [
		'layout',
		'forest',
		'level',
		'radii',
		'ringRadii',
		'placement'
	],
	#category : 'Laymina-Layouts-Tree',
	#package : 'Laymina',
	#tag : 'Layouts-Tree'
}

{ #category : 'private' }
LmBalloonTreeRun >> angleNeededBy: aCollection at: aRadius [
	"Answer the angle the subtree circles of aCollection take on a ring of aRadius: a circle of radius h whose center is on the ring sees 2 arcsin(h / aRadius) of it."

	^ aCollection inject: 0 into: [ :sum :each | sum + (2 * ((self halfOf: each) / aRadius min: 1) arcSin) ]
]

{ #category : 'private' }
LmBalloonTreeRun >> computeRadii [
	"From the leaves up, give each node the radius of its ring of children and the radius of the circle enclosing its subtree."

	forest order reverseDo: [ :each |
		| own children ring |
		own := self ownRadiusOf: each.
		children := forest childrenOf: each.
		children ifEmpty: [ radii at: each put: own ] ifNotEmpty: [
			ring := self ringRadiusFor: children around: own span: (self spanOf: each).
			ringRadii at: each put: ring.
			radii at: each put: (own max: ring + (children inject: 0 into: [ :max :child | max max: (radii at: child) ])) ] ]
]

{ #category : 'private' }
LmBalloonTreeRun >> halfOf: aNode [
	"Answer the room a child needs on each side of its center along the ring: the radius of its subtree and half the gap."

	^ (radii at: aNode) + (layout nodeGap / 2)
]

{ #category : 'private' }
LmBalloonTreeRun >> ownRadiusOf: aNode [
	"Answer the radius of the circle enclosing the box of aNode."

	^ (level extentOf: aNode) r / 2
]

{ #category : 'private' }
LmBalloonTreeRun >> place: aNode at: aPoint facing: anAngle [
	"Put the center of aNode at aPoint and its children on its ring, around anAngle, the direction away from its parent."

	placement centerAt: aNode put: aPoint.
	(forest isLeaf: aNode) ifTrue: [ ^ self ].
	self
		placeChildren: (forest childrenOf: aNode)
		around: aPoint
		ring: (ringRadii at: aNode)
		facing: anAngle
]

{ #category : 'private' }
LmBalloonTreeRun >> placeChildren: aCollection around: aPoint ring: aRadius facing: anAngle [
	"Give each node of aCollection, siblings, a sector of the angle they may take, centered on anAngle, as wide as the angle its subtree needs plus an equal share of what is left; put it in the middle of its sector, on the ring of aRadius around aPoint."

	| span share angle |
	span := self spanForDepth: (forest depthOf: aCollection first).
	share := (span - (self angleNeededBy: aCollection at: aRadius) max: 0) / aCollection size.
	angle := anAngle - (span / 2).
	aCollection do: [ :each |
		| width middle |
		width := 2 * ((self halfOf: each) / aRadius min: 1) arcSin + share.
		middle := angle + (width / 2).
		self place: each at: aPoint + (middle cos @ middle sin * aRadius) facing: middle.
		angle := angle + width ]
]

{ #category : 'running' }
LmBalloonTreeRun >> placement [
	"Answer the placement of the forest: a single root at the origin, several roots around it."

	| roots |
	level isEmpty ifTrue: [ ^ placement ].
	roots := forest roots.
	self computeRadii.
	roots size = 1
		ifTrue: [ self place: roots first at: 0 @ 0 facing: layout startAngle degreesToRadians ]
		ifFalse: [
			self
				placeChildren: roots
				around: 0 @ 0
				ring: (self ringRadiusFor: roots around: 0 span: Float twoPi)
				facing: layout startAngle degreesToRadians ].
	^ placement
]

{ #category : 'private' }
LmBalloonTreeRun >> ringRadiusFor: aCollection around: anOwnRadius span: aSpan [
	"Answer the smallest radius of a ring around a node of anOwnRadius where the subtree circles of aCollection fit in aSpan without overlapping each other nor the node, and at least the minimum radius. The angle needed decreases as the radius grows, so a binary search between a radius too small and one large enough finds it."

	| low high total |
	low := aCollection inject: layout minimumRadius into: [ :max :each | max max: anOwnRadius + layout nodeGap + (radii at: each) ].
	low := low max: 0.001.
	(self angleNeededBy: aCollection at: low) <= aSpan ifTrue: [ ^ low ].
	total := aCollection inject: 0 into: [ :sum :each | sum + (self halfOf: each) ].
	high := Float pi * total / aSpan max: low.
	40 timesRepeat: [
		| middle |
		middle := low + high / 2.
		(self angleNeededBy: aCollection at: middle) <= aSpan
			ifTrue: [ high := middle ]
			ifFalse: [ low := middle ] ].
	^ high
]

{ #category : 'running' }
LmBalloonTreeRun >> setLayout: aBalloonTreeLayout forest: aForest [

	layout := aBalloonTreeLayout.
	forest := aForest.
	level := aForest level.
	radii := IdentityDictionary new.
	ringRadii := IdentityDictionary new.
	placement := LmPlacement on: level
]

{ #category : 'private' }
LmBalloonTreeRun >> spanForDepth: anInteger [
	"Answer the angle nodes of depth anInteger may take around their parent: the full circle around the center (roots) or around a single root, the circle less the side of the parent otherwise, so that the edge to the parent crosses no subtree."

	^ (anInteger = 0 or: [ anInteger = 1 and: [ forest roots size = 1 ] ])
		  ifTrue: [ Float twoPi ]
		  ifFalse: [ Float twoPi - layout parentAngle degreesToRadians ]
]

{ #category : 'private' }
LmBalloonTreeRun >> spanOf: aNode [
	"Answer the angle the children of aNode may take."

	^ self spanForDepth: (forest depthOf: aNode) + 1
]
