"
I am one segment of an orthogonal route being nudged by `LmOrthoRouter`: the points at `index` and `index + 1` of the route, an Array I change in place. I tell the router which line I lie on (`coordinate:`), the range I cover (`low:`, `high:`), and which way my route goes before and after me (`turn:`), from which the router orders the segments sharing a line.

```
        o           moveTo: across: #y moves my two points;
        |           the segments before and after me stretch
   o----o====o---o
             me
```

## Examples

```
LmRouteSegment exampleNudged
```

## Usage

`LmOrthoRouter>>nudge:across:` creates one of me for each horizontal (then vertical) segment of the routes, groups us by line, and moves each of us to its track with `moveTo:across:`. I live only during nudging.

## Implementation Notes

- My selectors take the coordinate my two points share, `#y` for a horizontal segment and `#x` for a vertical one, so the router handles both directions with the same code.
- I do not copy the route: moving me changes the route the router answers.
"
Class {
	#name : 'LmRouteSegment',
	#superclass : 'Object',
	#instVars : [
		'route',
		'index'
	],
	#category : 'Laymina-Routing',
	#package : 'Laymina',
	#tag : 'Routing'
}

{ #category : 'examples' }
LmRouteSegment class >> exampleNudged [
	"Inspect the route of instanceHorizontal after its middle segment moved 5 down: the two vertical segments stretch, and the route stays orthogonal."

	<example>
	| segment |
	segment := self instanceHorizontal.
	segment moveTo: 35 across: #y.
	^ segment inspect
]

{ #category : 'instances' }
LmRouteSegment class >> instanceHorizontal [
	"The middle segment of a route going under an obstacle, from 15@30 to 195@30."

	<sampleInstance>
	^ self
		  route: {
			  (15 @ 20).
			  (15 @ 30).
			  (195 @ 30).
			  (195 @ 20) }
		  index: 2
]

{ #category : 'instance creation' }
LmRouteSegment class >> route: anArray index: anInteger [
	"Answer the segment from the point at anInteger in anArray to the next one."

	^ self new setRoute: anArray index: anInteger
]

{ #category : 'accessing' }
LmRouteSegment >> coordinate: aSelector [
	"Answer the coordinate my two points share: #y for a horizontal segment."

	^ self valueOf: self start at: aSelector
]

{ #category : 'accessing' }
LmRouteSegment >> end [

	^ route at: index + 1
]

{ #category : 'accessing' }
LmRouteSegment >> high: aSelector [

	^ (self valueOf: self start at: aSelector) max: (self valueOf: self end at: aSelector)
]

{ #category : 'accessing' }
LmRouteSegment >> length: aSelector [
	"Answer my length, aSelector being the coordinate my two points share."

	| along |
	along := aSelector = #y
		         ifTrue: [ #x ]
		         ifFalse: [ #y ].
	^ (self high: along) - (self low: along)
]

{ #category : 'accessing' }
LmRouteSegment >> low: aSelector [

	^ (self valueOf: self start at: aSelector) min: (self valueOf: self end at: aSelector)
]

{ #category : 'moving' }
LmRouteSegment >> moveTo: aNumber across: aSelector [
	"Move my two points so that their aSelector coordinate is aNumber; the segments before and after me stretch, and the route stays orthogonal."

	{
		index.
		(index + 1) } do: [ :each |
			| point |
			point := route at: each.
			route at: each put: (aSelector = #y
				 ifTrue: [ point x @ aNumber ]
				 ifFalse: [ aNumber @ point y ]) ]
]

{ #category : 'printing' }
LmRouteSegment >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		print: self start;
		nextPutAll: ' - ';
		print: self end;
		nextPut: $)
]

{ #category : 'accessing' }
LmRouteSegment >> route [

	^ route
]

{ #category : 'initialization' }
LmRouteSegment >> setRoute: anArray index: anInteger [

	route := anArray.
	index := anInteger
]

{ #category : 'accessing' }
LmRouteSegment >> start [

	^ route at: index
]

{ #category : 'accessing' }
LmRouteSegment >> turn: aSelector [
	"Answer where my route goes before and after me, across my line: -2 when both its neighbor points have smaller aSelector coordinates, 2 when both are larger, in between otherwise. A route ending on me counts as going nowhere at that end."

	| line before after |
	line := self coordinate: aSelector.
	before := route at: index - 1 ifAbsent: [ self start ].
	after := route at: index + 2 ifAbsent: [ self end ].
	^ ((self valueOf: before at: aSelector) - line) sign + ((self valueOf: after at: aSelector) - line) sign
]

{ #category : 'private' }
LmRouteSegment >> valueOf: aPoint at: aSelector [
	"Answer the y of aPoint when aSelector is #y, its x otherwise."

	^ aSelector = #y
		  ifTrue: [ aPoint y ]
		  ifFalse: [ aPoint x ]
]
