"
I find one orthogonal route between two rectangles, around obstacles, for `LmOrthoRouter`. I run an A* search on a grid made of the lines through the sides of the padded obstacles and through the ports of the two ends; a state is a grid point with the direction the route arrives in, so that a bend can cost `bendCost` on top of the length.

```
   x=..  each side of an obstacle and each port gives a line
    |    |      |
  --+----+------+--     a route runs along these lines,
    |    |######|       never inside an obstacle (#),
  --+----+######+--     on its border at most
    |    |######|
  --+----+------+--
```

## Examples

```
LmOrthoSearch exampleAroundAnObstacle
```

## Design Rationale

- **The grid is enough.** Between two consecutive lines nothing changes: a segment is free if its two ends and its middle are outside every obstacle (`neighborOf:toward:`).
- **Ports in the middle of each side.** A route leaves the source and enters the target through the middle of a side, `margin` straight out of it, so that it never starts along a node border.
- **One search for all sides.** The four source ports are pushed at the start and the four target ports lead to a goal state, so a single search finds the best pair of sides; arriving at a target port in another direction than the side costs a bend.
- **A* with the Manhattan distance** to the nearest target port, which never overestimates, so the route found is the cheapest.

## Usage

`LmOrthoRouter>>pointsOf:in:` creates one of me per edge, sets `margin:`, `bendCost:` and `obstacles:`, and sends `pathFrom:to:` once. I keep the state of that search; I am not reused.

## Implementation Notes

- My answer holds every grid point passed, straight ones included; `LmOrthoRouter` removes them.
- Checking a point against the obstacles is linear in their number; it is the main cost on large graphs.
"
Class {
	#name : 'LmOrthoSearch',
	#superclass : 'Object',
	#instVars : [
		'margin',
		'bendCost',
		'obstacles',
		'targets',
		'xs',
		'ys',
		'costs',
		'parents',
		'heap'
	],
	#category : 'Laymina-Routing',
	#package : 'Laymina',
	#tag : 'Routing'
}

{ #category : 'examples' }
LmOrthoSearch class >> exampleAroundAnObstacle [
	"Inspect the route from a box on the left of the obstacle to a box on its right: it leaves through the bottom, runs along the bottom of the obstacle and enters through the bottom. The points include every grid point passed, straight ones too."

	<example>
	^ (self instanceAroundAnObstacle pathFrom: (0 @ 0 corner: 30 @ 20) to: (180 @ 0 corner: 210 @ 20)) inspect
]

{ #category : 'instances' }
LmOrthoSearch class >> instanceAroundAnObstacle [
	"A search with a margin of 10, a bend cost of 30 and one obstacle, the padded box of a node between 90@0 and 120@20."

	<sampleInstance>
	^ self new
		  margin: 10;
		  bendCost: 30;
		  obstacles: { (80 @ -10 corner: 130 @ 30) };
		  yourself
]

{ #category : 'accessing' }
LmOrthoSearch >> bendCost: aNumber [

	bendCost := aNumber
]

{ #category : 'private' }
LmOrthoSearch >> bendFrom: aDirection to: anotherDirection [

	^ aDirection = anotherDirection
		  ifTrue: [ 0 ]
		  ifFalse: [ bendCost ]
]

{ #category : 'private' }
LmOrthoSearch >> coordinateAfter: aNumber by: aStep in: aSortedArray ifNone: aBlock [
	"Answer the coordinate aStep places after aNumber in aSortedArray (before it when aStep is negative), or the value of aBlock past the ends."

	| index |
	index := aSortedArray findBinaryIndex: [ :each | aNumber - each ].
	^ aSortedArray at: index + aStep ifAbsent: aBlock
]

{ #category : 'private' }
LmOrthoSearch >> directions [

	^ {
		  (1 @ 0).
		  (-1 @ 0).
		  (0 @ 1).
		  (0 @ -1) }
]

{ #category : 'private' }
LmOrthoSearch >> estimateFrom: aState [
	"Answer a cost that is never more than what is left to pay from aState: the Manhattan distance to the nearest target port. A goal state has nothing left to pay."

	aState second ifNil: [ ^ 0 ].
	^ targets inject: Float infinity into: [ :min :each |
		  | delta |
		  delta := each second - aState first.
		  min min: delta x abs + delta y abs ]
]

{ #category : 'private' }
LmOrthoSearch >> expand: aState cost: aNumber [
	"Push the states reachable from aState: the next grid point in each direction but backward, and the goal when aState is a target port."

	| point direction |
	point := aState first.
	direction := aState second.
	targets do: [ :each |
		each second = point ifTrue: [
			self
				push: {
					each first.
					nil }
				cost: aNumber + margin + (self bendFrom: direction to: each third negated)
				parent: aState ] ].
	self directions do: [ :each |
		each = direction negated ifFalse: [
			(self neighborOf: point toward: each) ifNotNil: [ :next |
				self
					push: {
						next.
						each }
					cost: aNumber + (next x - point x) abs + (next y - point y) abs + (self bendFrom: direction to: each)
					parent: aState ] ] ]
]

{ #category : 'private' }
LmOrthoSearch >> gridThrough: aCollectionOfPorts [
	"Build the lines routes run on, as sorted coordinates: one through each side of each obstacle and through each port, horizontal and vertical."

	| xSet ySet |
	xSet := Set new.
	ySet := Set new.
	obstacles do: [ :each |
		xSet
			add: each left;
			add: each right.
		ySet
			add: each top;
			add: each bottom ].
	aCollectionOfPorts do: [ :each |
		xSet add: each second x.
		ySet add: each second y ].
	xs := xSet asArray sort.
	ys := ySet asArray sort
]

{ #category : 'private' }
LmOrthoSearch >> isFree: aPoint [
	"Answer whether aPoint lies inside no obstacle; the borders of the obstacles are free."

	^ obstacles noneSatisfy: [ :each |
		  aPoint x > each left and: [ aPoint x < each right and: [ aPoint y > each top and: [ aPoint y < each bottom ] ] ] ]
]

{ #category : 'accessing' }
LmOrthoSearch >> margin: aNumber [

	margin := aNumber
]

{ #category : 'private' }
LmOrthoSearch >> neighborOf: aPoint toward: aDirection [
	"Answer the next grid point from aPoint in aDirection, or nil when there is none or the way to it crosses an obstacle."

	| next |
	next := aDirection x isZero
		        ifTrue: [
			        aPoint x @ (self
				         coordinateAfter: aPoint y
				         by: aDirection y
				         in: ys
				         ifNone: [ ^ nil ]) ]
		        ifFalse: [
			        (self
				         coordinateAfter: aPoint x
				         by: aDirection x
				         in: xs
				         ifNone: [ ^ nil ]) @ aPoint y ].
	((self isFree: next) and: [ self isFree: aPoint + next / 2 ]) ifFalse: [ ^ nil ].
	^ next
]

{ #category : 'accessing' }
LmOrthoSearch >> obstacles: aCollection [
	"Set the rectangles, already padded, that routes go around and never enter."

	obstacles := aCollection
]

{ #category : 'searching' }
LmOrthoSearch >> pathFrom: aSourceRectangle to: aTargetRectangle [
	"Answer the points of the cheapest orthogonal route leaving aSourceRectangle and entering aTargetRectangle through the middle of one of their sides, or nil when the obstacles leave no way. A route costs its length plus bendCost for each bend."

	| sources |
	sources := self portsOf: aSourceRectangle.
	targets := self portsOf: aTargetRectangle.
	self gridThrough: sources , targets.
	costs := Dictionary new.
	parents := Dictionary new.
	heap := Heap sortBlock: [ :a :b | a first <= b first ].
	sources do: [ :port |
		self
			push: {
				port second.
				port third }
			cost: margin
			parent: {
				port first.
				nil } ].
	[ heap isEmpty ] whileFalse: [
		| entry state |
		entry := heap removeFirst.
		state := entry third.
		(costs at: state) < entry second ifFalse: [
			state second ifNil: [ ^ self pathTo: state ].
			self expand: state cost: entry second ] ].
	^ nil
]

{ #category : 'private' }
LmOrthoSearch >> pathTo: aGoalState [
	"Answer the points from the source border to the target border, following the parents back from aGoalState."

	| points state |
	points := OrderedCollection new.
	state := aGoalState.
	[ state isNil ] whileFalse: [
		points addFirst: state first.
		state := parents at: state ifAbsent: [ nil ] ].
	^ points asArray
]

{ #category : 'private' }
LmOrthoSearch >> portsOf: aRectangle [
	"Answer, for each side of aRectangle, its middle point, the point margin away from it outside, and the outward direction."

	^ self directions collect: [ :each |
		  | border |
		  border := aRectangle floatCenter + (aRectangle extent / 2 * each).
		  {
			  border.
			  (border + (each * margin)).
			  each } ]
]

{ #category : 'private' }
LmOrthoSearch >> push: aState cost: aNumber parent: aParentState [
	"Record aState as reached for aNumber when that is cheaper than before."

	aNumber < (costs at: aState ifAbsent: [ Float infinity ]) ifFalse: [ ^ self ].
	costs at: aState put: aNumber.
	parents at: aState put: aParentState.
	heap add: {
		(aNumber + (self estimateFrom: aState)).
		aNumber.
		aState }
]
