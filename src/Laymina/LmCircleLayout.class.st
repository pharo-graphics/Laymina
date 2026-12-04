"
I put the nodes of a level on one circle, or on an arc of it, in level order or in an order crossing fewer edges (`nodeOrder`), clockwise from `startAngle`. Neighbors are spaced by their sizes, so a large node gets more of the circle than a small one. See `LmLayout` for what all layouts share.

```
              a
          h       b        level order, clockwise from
                           startAngle; a large node gets
        g           c      more of the circle
                           (an arc when the span is less
          f       d        than 360 degrees)
              e
```

## Examples

```
LmCircleLayout exampleCollectionHierarchy
```

`LmBlocGraphBuilder exampleCircle`, `LmBlocGraphBuilder exampleHalfCircle` and `LmBlocGraphBuilder exampleCircleFewerCrossings` (package `Laymina-Bloc`) show the drawings. `LmCenteredCircleLayout` puts a node in the middle; `LmOvalLayout` stretches the circle.

## Design Rationale

- **No overlap, whatever the sizes.** The distance between two neighbors is measured in a straight line (a chord), not along the circle: a chord is shorter than its arc, so spacing by arcs lets neighbors touch when there are few nodes. Diagonals are used so that nodes stay apart whatever their angle on the circle.
- **One circle per level.** All nodes share the circle, whatever their connected components. Edges are drawn by the router, across the circle.
- **The order is the user's unless asked.** By default edges do not change the order, which is the order of the level: a user who sorted the nodes keeps that order. With `nodeOrder` `#fewerCrossings`, an `LmCircularCrossingReducer` looks for an order whose chords cross less (GraphDrawing's crossing optimization); it never gives more crossings than the level order.

## Usage

1. Users create me (`LmCircleLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`:
	- `gap` (10): extra space between two neighbors.
	- `minimumRadius` (0): the radius never gets smaller; extra room is spread evenly between all neighbors.
	- `startAngle` (-90): angle of the first node, in degrees, clockwise from the right; -90 is the top.
	- `sweepAngle` (360): angle the nodes are spread over, in degrees, from `startAngle`. Below 360 the nodes are on an arc: the last one is not followed by the first one, so with 180 they face each other across the circle (`instanceHalfCircle`).
	- `nodeOrder` (`#given`): `#given` keeps the level order, `#fewerCrossings` reorders the nodes to cross fewer edges.
3. I keep no state between two calls of `place:`.

## Implementation Notes

1. **Spacings** (`spacingsOf:`, `stepSpacingsOf:`): each node must keep its center at s = (its diagonal + the diagonal of the next node) / 2 + `gap` from the next one; on a whole circle the last node wraps to the first, on an arc it does not.
2. **Radius** (`radiusFor:atLeast:`, `radiusFitting:from:`): on a circle of radius R, a chord of length s spans the angle 2 arcsin(s / 2R). These angles shrink as R grows, so the smallest R whose angles add up to at most the sweep angle (2π for a whole circle) is found by bisection, starting from half of the largest spacing (the smallest radius any chord fits in) and doubling until the angles fit. It is then raised to `minimumRadius`.
3. **Angles** (`anglesFor:radius:`): each step between two neighbors is its chord angle, scaled so that all steps add up to exactly the sweep angle.
4. **Placement** (`placeRingOf:in:atLeast:`, used by `place:` and by `LmCenteredCircleLayout`): the level is first reordered as `nodeOrder` says (`orderedLevelOf:`), since spacings depend on the order; centers are put at R (cos a, sin a), starting at `startAngle` and advancing by each step.

Costs: linear in the number of nodes, times the 60 steps of the bisection; reordering costs more (see `LmCircularCrossingReducer`).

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
		'startAngle',
		'sweepAngle',
		'nodeOrder'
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
LmCircleLayout class >> instanceFewerCrossings [
	"A circle whose nodes are ordered to cross fewer edges."

	<sampleInstance>
	^ self new
		  nodeOrder: #fewerCrossings;
		  yourself
]

{ #category : 'instances' }
LmCircleLayout class >> instanceHalfCircle [
	"A half circle opening upward: the first node on the right, the last on the left."

	<sampleInstance>
	^ self new
		  startAngle: 0;
		  sweepAngle: 180;
		  yourself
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
		help: 'Angle in degrees of the first node; -90 puts it at the top, the next ones follow clockwise.'.
	(aBuilder number: #sweepAngle)
		label: 'Sweep angle';
		default: 360;
		minimum: 1;
		maximum: 360;
		help:
			'Angle in degrees the nodes are spread over from the start angle: 360 for a whole circle, 180 for a half circle (the first and the last node then face each other).'.
	(aBuilder choice: #nodeOrder)
		label: 'Node order';
		choices: #( #given #fewerCrossings );
		default: #given;
		help:
			'Order of the nodes around the circle: their own order, or an order found to cross fewer edges (neighbors next to each other, then each node moved to its best place).'
]

{ #category : 'samples' }
LmCircleLayout class >> sampleMonticello [

	<layoutSample>
	^ self monticelloSample
		  name: 'Monticello references, fewer crossings';
		  description:
			  'Forty-three Monticello classes referencing each other, ordered on the circle to cross fewer edges (about 80 crossings instead of 800).';
		  parameters: { (#nodeOrder -> #fewerCrossings) };
		  yourself
]

{ #category : 'samples' }
LmCircleLayout class >> sampleMultigraph [

	<layoutSample>
	^ self multigraphSample
]

{ #category : 'samples' }
LmCircleLayout class >> sampleNestedBoxes [
	<layoutSample>
	^ self nestedSample
]

{ #category : 'samples' }
LmCircleLayout class >> sampleRing [

	<layoutSample>
	^ self ringSample
]

{ #category : 'samples' }
LmCircleLayout class >> sampleShuffledRing [

	<layoutSample>
	^ self newSample
		  name: 'Shuffled ring, fewer crossings';
		  description: 'The ring of twelve given in a scrambled order: ordering the nodes to cross less finds the ring again.';
		  nodes: #( 1 7 4 10 2 8 5 11 3 9 6 12 );
		  edges: self ringEdges;
		  parameters: { (#nodeOrder -> #fewerCrossings) };
		  yourself
]

{ #category : 'private' }
LmCircleLayout >> angleSumFor: aCollection radius: aNumber [
	"Answer the total angle taken around a circle of radius aNumber by chords of the lengths of aCollection."

	^ aCollection inject: 0 into: [ :sum :each | sum + ((each / (2 * aNumber) min: 1) arcSin * 2) ]
]

{ #category : 'private' }
LmCircleLayout >> anglesFor: aLevel radius: aNumber [
	"Answer the angle from each node to the next one: the angle of its chord, scaled so that the angles fill the sweep angle (this spreads the extra room evenly when the radius is larger than needed). On an arc, the last node has no next one: its angle is 0."

	| angles total sweep |
	sweep := sweepAngle degreesToRadians.
	angles := (self stepSpacingsOf: aLevel) collect: [ :each | (each / (2 * aNumber) min: 1) arcSin * 2 ].
	total := angles inject: 0 into: [ :sum :each | sum + each ].
	angles := total isZero
		          ifTrue: [ Array new: angles size withAll: sweep / angles size ]
		          ifFalse: [ angles collect: [ :each | each * sweep / total ] ].
	^ self isFullCircle
		  ifTrue: [ angles ]
		  ifFalse: [ angles , #( 0 ) ]
]

{ #category : 'accessing' }
LmCircleLayout >> gap [

	^ gap
]

{ #category : 'accessing' }
LmCircleLayout >> gap: aNumber [

	gap := aNumber
]

{ #category : 'initialization' }
LmCircleLayout >> initialize [

	super initialize.
	gap := 10.
	minimumRadius := 0.
	startAngle := -90.
	sweepAngle := 360.
	nodeOrder := #given
]

{ #category : 'private' }
LmCircleLayout >> isFullCircle [

	^ sweepAngle >= 360
]

{ #category : 'accessing' }
LmCircleLayout >> minimumRadius [

	^ minimumRadius
]

{ #category : 'accessing' }
LmCircleLayout >> minimumRadius: aNumber [

	minimumRadius := aNumber
]

{ #category : 'accessing' }
LmCircleLayout >> nodeOrder [

	^ nodeOrder
]

{ #category : 'accessing' }
LmCircleLayout >> nodeOrder: aSymbol [

	nodeOrder := aSymbol
]

{ #category : 'private' }
LmCircleLayout >> orderedLevelOf: aLevel [
	"Answer aLevel with its nodes in the order they go around the circle: their own order, or one with fewer edge crossings (LmCircularCrossingReducer)."

	| reducer |
	nodeOrder = #fewerCrossings ifFalse: [ ^ aLevel ].
	reducer := LmCircularCrossingReducer on: aLevel.
	reducer reduce.
	^ aLevel reorderedAs: reducer order
]

{ #category : 'placing' }
LmCircleLayout >> place: aLevel [
	"All nodes share one circle, or an arc of sweepAngle degrees, whatever their components; each node is one chord angle after the previous one."

	| placement |
	placement := LmPlacement on: aLevel.
	self placeRingOf: aLevel in: placement atLeast: minimumRadius.
	^ placement
]

{ #category : 'placing' }
LmCircleLayout >> placeRingOf: aLevel in: aPlacement atLeast: aRadius [
	"Put the centers of the nodes of aLevel in aPlacement around 0 @ 0, in the order nodeOrder says, on the smallest circle of radius aRadius at least that keeps them apart, from the start angle."

	| ring radius angles angle |
	ring := self orderedLevelOf: aLevel.
	radius := self radiusFor: ring atLeast: aRadius.
	angles := ring size < 2
		          ifTrue: [ #( 0 ) ]
		          ifFalse: [ self anglesFor: ring radius: radius ].
	angle := startAngle degreesToRadians.
	ring nodes with: angles do: [ :each :step |
		aPlacement centerAt: each put: angle cos @ angle sin * radius.
		angle := angle + step ]
]

{ #category : 'private' }
LmCircleLayout >> radiusFitting: aCollectionOfSpacings from: aRadius [
	"Answer the smallest radius, from aRadius (the smallest one any chord fits in), whose chord angles add up to at most the sweep angle. The angles of the chords shrink as the radius grows, so it is found by bisection."

	| limit low high |
	limit := sweepAngle degreesToRadians.
	(self angleSumFor: aCollectionOfSpacings radius: aRadius) <= limit ifTrue: [ ^ aRadius ].
	low := aRadius.
	high := low * 2.
	[ (self angleSumFor: aCollectionOfSpacings radius: high) > limit ] whileTrue: [ high := high * 2 ].
	60 timesRepeat: [
		| middle |
		middle := low + high / 2.
		(self angleSumFor: aCollectionOfSpacings radius: middle) > limit
			ifTrue: [ low := middle ]
			ifFalse: [ high := middle ] ].
	^ high
]

{ #category : 'placing' }
LmCircleLayout >> radiusFor: aLevel [
	"Answer the radius of my circle for aLevel, never less than the minimum radius."

	^ self radiusFor: aLevel atLeast: minimumRadius
]

{ #category : 'private' }
LmCircleLayout >> radiusFor: aLevel atLeast: aRadius [
	"Answer the smallest radius, never less than aRadius, at which every center is at least its spacing (half of both diagonals plus the gap) from the next one, measured in a straight line, the steps fitting in the sweep angle."

	| spacings low |
	aLevel size < 2 ifTrue: [ ^ aRadius ].
	spacings := self stepSpacingsOf: aLevel.
	low := (spacings inject: 0 into: [ :max :each | max max: each ]) / 2.
	low isZero ifTrue: [ ^ aRadius ].
	^ aRadius max: (self radiusFitting: spacings from: low)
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

{ #category : 'private' }
LmCircleLayout >> stepSpacingsOf: aLevel [
	"Answer the spacings between consecutive nodes: around the whole circle, the last node is followed by the first one; on an arc, it is not."

	| spacings |
	spacings := self spacingsOf: aLevel.
	^ self isFullCircle
		  ifTrue: [ spacings ]
		  ifFalse: [ spacings allButLast ]
]

{ #category : 'accessing' }
LmCircleLayout >> sweepAngle [
	"Answer the angle in degrees the nodes are spread over, from the start angle: 360 for a whole circle."

	^ sweepAngle
]

{ #category : 'accessing' }
LmCircleLayout >> sweepAngle: aNumber [

	sweepAngle := aNumber
]
