"
I put the nodes of a level on one circle, in level order, clockwise from `startAngle`. Neighbors are spaced by their sizes, so a large node gets more of the circle than a small one. See `LmLayout` for what all layouts share.

## Examples

```
LmCircleLayout exampleCollectionHierarchy
```

`LmBlocGraphBuilder exampleCircle` (package `Laymina-Bloc`) shows the drawing.

## Design Rationale

- **No overlap, whatever the sizes.** The distance between two neighbors is measured in a straight line (a chord), not along the circle: a chord is shorter than its arc, so spacing by arcs lets neighbors touch when there are few nodes. Diagonals are used so that nodes stay apart whatever their angle on the circle.
- **One circle per level.** All nodes share the circle, whatever their connected components; edges do not change the order, which is the order of the level. Edges are drawn by the router, across the circle.

## Usage

1. Users create me (`LmCircleLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`:
	- `gap` (10): extra space between two neighbors.
	- `minimumRadius` (0): the radius never gets smaller; extra room is spread evenly between all neighbors.
	- `startAngle` (-90): angle of the first node, in degrees, clockwise from the right; -90 is the top.
3. I keep no state between two calls of `place:`.

## Implementation Notes

1. **Spacings** (`spacingsOf:`): each node must keep its center at s = (its diagonal + the diagonal of the next node) / 2 + `gap` from the next one, the last node wrapping to the first.
2. **Radius** (`radiusFor:`): on a circle of radius R, a chord of length s spans the angle 2 arcsin(s / 2R). These angles shrink as R grows, so the smallest R whose angles add up to at most 2π is found by bisection, starting from half of the largest spacing (the smallest radius any chord fits in) and doubling until the angles fit. It is then raised to `minimumRadius`.
3. **Angles** (`anglesFor:radius:`): each step between two neighbors is its chord angle, scaled so that all steps add up to exactly 2π.
4. **Placement** (`place:`): centers are put at R (cos a, sin a), starting at `startAngle` and advancing by each step.

Costs: linear in the number of nodes, times the 60 steps of the bisection.

## Invariants and Assumptions

- All centers are at the same distance from the center of the circle.
- Two neighbors are at least half of their two diagonals plus `gap` apart, so their rectangles never overlap; a level of one node is placed at `minimumRadius` from the center.
"
Class {
	#name : 'LmCircleLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'gap',
		'minimumRadius',
		'startAngle'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmCircleLayout class >> description [

	^ 'Puts the nodes on one circle, in their order, clockwise from the start angle. Each node is as far from the next one as half of their two diagonals plus the gap, in a straight line, so nodes of different sizes do not overlap; the radius is the smallest that closes the circle.'
]

{ #category : 'instances' }
LmCircleLayout class >> instanceLarge [
	"A circle of radius 150 at least, starting on the right."

	<sampleInstance>
	^ self new
		  minimumRadius: 150;
		  startAngle: 0;
		  yourself
]

{ #category : 'describing' }
LmCircleLayout class >> layoutName [

	^ 'Circle'
]

{ #category : 'describing' }
LmCircleLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #gap)
		label: 'Gap';
		default: 10;
		minimum: 0;
		help: 'Space left between two neighbor nodes along the circle.'.
	(aBuilder number: #minimumRadius)
		label: 'Minimum radius';
		default: 0;
		minimum: 0;
		help: 'The circle is never smaller than this, even with few nodes.'.
	(aBuilder number: #startAngle)
		label: 'Start angle';
		default: -90;
		help: 'Angle in degrees of the first node; -90 puts it at the top, the next ones follow clockwise.'
]

{ #category : 'samples' }
LmCircleLayout class >> sampleSmall [
	"Answer a ring of twelve numbers with two chords."

	^ self sampleOn: self ringOfTwelve
]

{ #category : 'private' }
LmCircleLayout >> angleSumFor: aCollection radius: aNumber [
	"Answer the total angle taken around a circle of radius aNumber by chords of the lengths of aCollection."

	^ aCollection inject: 0 into: [ :sum :each | sum + ((each / (2 * aNumber) min: 1) arcSin * 2) ]
]

{ #category : 'private' }
LmCircleLayout >> anglesFor: aLevel radius: aNumber [
	"Answer the angle from each node to the next one around the circle: the angle of its chord, scaled so that the angles close the circle (this spreads the extra room evenly when the radius is larger than needed)."

	| spacings angles total |
	spacings := self spacingsOf: aLevel.
	angles := spacings collect: [ :each | (each / (2 * aNumber) min: 1) arcSin * 2 ].
	total := angles inject: 0 into: [ :sum :each | sum + each ].
	total isZero ifTrue: [ ^ Array new: angles size withAll: Float twoPi / angles size ].
	^ angles collect: [ :each | each * Float twoPi / total ]
]

{ #category : 'accessing' }
LmCircleLayout >> gap [

	^ gap
]

{ #category : 'accessing' }
LmCircleLayout >> gap: aNumber [

	gap := aNumber
]

{ #category : 'accessing' }
LmCircleLayout >> minimumRadius [

	^ minimumRadius
]

{ #category : 'accessing' }
LmCircleLayout >> minimumRadius: aNumber [

	minimumRadius := aNumber
]

{ #category : 'placing' }
LmCircleLayout >> place: aLevel [
	"All nodes share one circle, whatever their components; each node is one chord angle after the previous one."

	| placement radius angles angle |
	placement := LmPlacement on: aLevel.
	radius := self radiusFor: aLevel.
	angles := aLevel size < 2
		          ifTrue: [ #( 0 ) ]
		          ifFalse: [ self anglesFor: aLevel radius: radius ].
	angle := startAngle degreesToRadians.
	aLevel nodes with: angles do: [ :each :step |
		placement centerAt: each put: angle cos @ angle sin * radius.
		angle := angle + step ].
	^ placement
]

{ #category : 'placing' }
LmCircleLayout >> radiusFor: aLevel [
	"Answer the smallest radius at which every center is at least its spacing (half of both diagonals plus the gap) from the next one, measured in a straight line, and never less than the minimum radius. The angles of the chords shrink as the radius grows, so the radius closing the circle is found by bisection."

	| spacings low high |
	aLevel size < 2 ifTrue: [ ^ minimumRadius ].
	spacings := self spacingsOf: aLevel.
	low := (spacings inject: 0 into: [ :max :each | max max: each ]) / 2.
	low isZero ifTrue: [ ^ minimumRadius ].
	(self angleSumFor: spacings radius: low) <= Float twoPi ifTrue: [ ^ minimumRadius max: low ].
	high := low * 2.
	[ (self angleSumFor: spacings radius: high) > Float twoPi ] whileTrue: [ high := high * 2 ].
	60 timesRepeat: [
		| middle |
		middle := low + high / 2.
		(self angleSumFor: spacings radius: middle) > Float twoPi
			ifTrue: [ low := middle ]
			ifFalse: [ high := middle ] ].
	^ minimumRadius max: high
]

{ #category : 'private' }
LmCircleLayout >> spacingsOf: aLevel [
	"Answer, for each node, the distance its center must keep from the center of the next node around the circle: half of both diagonals plus the gap."

	| diagonals |
	diagonals := aLevel nodes collect: [ :each | (aLevel extentOf: each) r ].
	^ (1 to: diagonals size) collect: [ :index | (diagonals at: index) + (diagonals atWrap: index + 1) / 2 + gap ]
]

{ #category : 'accessing' }
LmCircleLayout >> startAngle [

	^ startAngle
]

{ #category : 'accessing' }
LmCircleLayout >> startAngle: aNumber [

	startAngle := aNumber
]
