"
I represent the place of a node drawn as a ring sector, as a sunburst draws its nodes (`LmSunburstLayout`): the part of the ring between `innerRadius` and `outerRadius` around `center`, from `startAngle` to `endAngle`, in degrees. An inner radius of 0 makes a pie slice, a sweep of 360 a full ring or disk.

## Examples

```
LmArc instanceQuarter
```

## Design Rationale

- **Angles follow Bloc** (`BlAnnulusSectorGeometry`): in degrees, 0 pointing right, growing clockwise on screen since y goes down. The Bloc adapter then draws me with no conversion.
- **A result keeps boxes, I keep the shape.** `LmLayoutResult` still gives every node its bounds, here my `bounds` (the smallest box around the sector), so the spatial index, the metrics and the other users of bounds keep working; `LmLayoutResult>>arcOf:` answers me for the exact shape, and its point searches use `containsPoint:`.

## Usage

1. `LmSunburstLayout` creates me (`center:innerRadius:outerRadius:startAngle:endAngle:`, center in the coordinates of the graph) and gives me to the result with `LmLayoutResult>>setArc:of:`.
2. `LmLayoutResult` uses `bounds` and `containsPoint:`; `LmBlocGraphBuilder` reads my radii and angles to shape the element of the node.

## Invariants and Assumptions

- I am immutable once created.
- `startAngle` <= `endAngle` <= `startAngle` + 360; `innerRadius` <= `outerRadius`.
"
Class {
	#name : 'LmArc',
	#superclass : 'Object',
	#instVars : [
		'center',
		'innerRadius',
		'outerRadius',
		'startAngle',
		'endAngle'
	],
	#category : 'Laymina-Result',
	#package : 'Laymina',
	#tag : 'Result'
}

{ #category : 'instance creation' }
LmArc class >> center: aPoint innerRadius: anInner outerRadius: anOuter startAngle: aStart endAngle: anEnd [

	^ self new
		  setCenter: aPoint
		  innerRadius: anInner
		  outerRadius: anOuter
		  startAngle: aStart
		  endAngle: anEnd
]

{ #category : 'instances' }
LmArc class >> instanceQuarter [
	"A quarter of a ring around 100 @ 100, between radii 50 and 100, from the right (0) down to the bottom (90)."

	<sampleInstance>
	^ self
		  center: 100 @ 100
		  innerRadius: 50
		  outerRadius: 100
		  startAngle: 0
		  endAngle: 90
]

{ #category : 'accessing' }
LmArc >> bounds [
	"Answer the smallest rectangle holding me: around the ends of my sweep on both radii and the points where my sweep crosses the axes."

	| points |
	self isFullTurn ifTrue: [ ^ center - outerRadius corner: center + outerRadius ].
	points := OrderedCollection new.
	{
		startAngle.
		endAngle } do: [ :angle |
			points
				add: (self pointAt: angle radius: innerRadius);
				add: (self pointAt: angle radius: outerRadius) ].
	#( 0 90 180 270 ) do: [ :angle | (self includesAngle: angle) ifTrue: [ points add: (self pointAt: angle radius: outerRadius) ] ].
	^ Rectangle encompassing: points
]

{ #category : 'accessing' }
LmArc >> center [

	^ center
]

{ #category : 'accessing' }
LmArc >> centroid [
	"Answer the middle of me: my center when I am a full disk, otherwise the point at my middle angle and middle radius (where Roassal's RSSunburstAttachPoint attaches edges)."

	(self isFullTurn and: [ innerRadius isZero ]) ifTrue: [ ^ center ].
	^ self pointAt: startAngle + endAngle / 2 radius: innerRadius + outerRadius / 2
]

{ #category : 'testing' }
LmArc >> containsPoint: aPoint [
	"Answer whether aPoint, in the coordinates of my center, lies in me, borders included."

	| vector distance |
	vector := aPoint - center.
	distance := vector r.
	(distance between: innerRadius and: outerRadius) ifFalse: [ ^ false ].
	distance isZero ifTrue: [ ^ true ].
	^ self includesAngle: (vector y arcTan: vector x) radiansToDegrees
]

{ #category : 'accessing' }
LmArc >> endAngle [

	^ endAngle
]

{ #category : 'testing' }
LmArc >> includesAngle: anAngle [
	"Answer whether the direction anAngle (degrees) lies within my sweep."

	self isFullTurn ifTrue: [ ^ true ].
	^ anAngle - startAngle \\ 360 <= self sweep
]

{ #category : 'accessing' }
LmArc >> innerRadius [

	^ innerRadius
]

{ #category : 'testing' }
LmArc >> isFullTurn [

	^ self sweep >= 360
]

{ #category : 'accessing' }
LmArc >> outerRadius [

	^ outerRadius
]

{ #category : 'private' }
LmArc >> pointAt: anAngle radius: aRadius [
	"Answer the point at anAngle (degrees, clockwise from the right) and aRadius from my center."

	| radians |
	radians := anAngle degreesToRadians.
	^ center + (aRadius * radians cos @ (aRadius * radians sin))
]

{ #category : 'printing' }
LmArc >> printOn: aStream [

	aStream
		<< 'LmArc(';
		print: innerRadius;
		<< '-';
		print: outerRadius;
		<< ' ';
		print: startAngle;
		<< '..';
		print: endAngle;
		<< ')'
]

{ #category : 'initialization' }
LmArc >> setCenter: aPoint innerRadius: anInner outerRadius: anOuter startAngle: aStart endAngle: anEnd [

	center := aPoint.
	innerRadius := anInner.
	outerRadius := anOuter.
	startAngle := aStart.
	endAngle := anEnd
]

{ #category : 'accessing' }
LmArc >> startAngle [

	^ startAngle
]

{ #category : 'accessing' }
LmArc >> sweep [
	"Answer how many degrees I cover."

	^ endAngle - startAngle
]
