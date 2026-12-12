"
I measure a drawing: I count the `crossings` between edge routes and their `bends`, and sum their `edgeLength`; `area` is the area of the whole drawing. These are the usual criteria of graph drawing; they turn ""this layout looks better"" into numbers, to compare two layouts, two settings of one layout, or a phase of `LmSugiyamaLayout` before and after a change. `LmLayoutResult>>metrics` answers me; `summary` names all my measures on one line.

```
   [a]     [b]        crossings: 1   (a-d crosses b-c)
     \     /          bends:     0
      \   /           edgeLength: sum of route lengths
       \ /            area:      width x height of the drawing
       / \
     [c] [d]
```

## Examples

```
LmLayoutMetrics exampleSugiyama
```

## Design Rationale

- **I read only the result.** Routes are taken in graph coordinates (`LmLayoutResult>>absolutePointsOf:`), so a route inside a compound node is measured where it is drawn. I need no toolkit, and the measures of a result do not depend on how it is shown.
- **What the drawing shows is measured, not what the layout planned.** A route is measured as the router drew it: the bends of long edges in a layered drawing count only with a router that follows them (`LmPolylineRouter`). Edges hidden by a layout (`LmTreeMapLayout`) have no route and are not measured.
- **A crossing is a point inside two segments of two different edges.** Routes touching at an end, which edges sharing a node often do, and overlapping collinear segments are not crossings. **Each crossing point counts once**: routes sharing a trunk (concentrated edges) or lying on one line, crossed by another route, give one crossing, as the eye sees it; so do three routes through one point. Two routes crossing at several points count each point.
- **A bend is a turn.** An inner point of a route on the straight line through its neighbors, or within about a thousandth of a radian of it, is not a bend.
- Node overlaps and symmetry are not measured yet.

## Usage

1. `LmLayoutResult>>metrics` creates me with `of:` each time it is sent; the layout studio (`LmLayoutStudioPresenter>>drawPreview`) shows my `summary` after each drawing.
2. I compute every measure when I am created and never change afterwards; a new result needs new metrics.

## Implementation Notes

- Counting crossings sorts the segments by their left end and compares each segment only with the segments starting before its right end (a sweep along x): close to linear when routes are short, quadratic in the worst case. A few hundred edges are measured in a few milliseconds.
- The tests on sides are exact for integer coordinates; with floats, a route ending exactly on another one may be counted either way.
"
Class {
	#name : 'LmLayoutMetrics',
	#superclass : 'Object',
	#instVars : [
		'crossings',
		'bends',
		'edgeLength',
		'area'
	],
	#category : 'Laymina-Result',
	#package : 'Laymina',
	#tag : 'Result'
}

{ #category : 'examples' }
LmLayoutMetrics class >> exampleSugiyama [
	"Inspect the measures of the Bloc package dependencies laid out in layers."

	<example>
	^ self instanceSugiyama inspect
]

{ #category : 'instances' }
LmLayoutMetrics class >> instanceSugiyama [
	"The measures of the Bloc package dependencies laid out in layers, their long edges bent."

	<sampleInstance>
	^ self of: LmSugiyamaLayout samplePackages graph computeLayout
]

{ #category : 'instance creation' }
LmLayoutMetrics class >> of: aLayoutResult [
	"Answer the measures of the drawing aLayoutResult describes."

	^ self new setResult: aLayoutResult
]

{ #category : 'accessing' }
LmLayoutMetrics >> area [

	^ area
]

{ #category : 'accessing' }
LmLayoutMetrics >> bends [

	^ bends
]

{ #category : 'private - measuring' }
LmLayoutMetrics >> bendsOf: aRoute [
	"Answer how many inner points of aRoute turn it; a point on the straight line through its neighbors is not a bend."

	| count |
	count := 0.
	2 to: aRoute size - 1 do: [ :index |
		(self isTurnFrom: (aRoute at: index) - (aRoute at: index - 1) to: (aRoute at: index + 1) - (aRoute at: index)) ifTrue: [
			count := count + 1 ] ].
	^ count
]

{ #category : 'private - measuring' }
LmLayoutMetrics >> containersOf: aNode [
	"Answer aNode and the nodes holding it."

	| found node |
	found := IdentitySet new.
	node := aNode.
	[ node isNotNil and: [ node isKindOf: LmNode ] ] whileTrue: [
		found add: node.
		node := node parent ].
	^ found
]

{ #category : 'private - measuring' }
LmLayoutMetrics >> crossingOf: aSegment and: anotherSegment [
	"Answer the point where two crossing segments (route index, start, end) meet."

	| start direction otherStart otherDirection |
	start := aSegment second.
	direction := aSegment third - start.
	otherStart := anotherSegment second.
	otherDirection := anotherSegment third - otherStart.
	^ start + (direction * ((otherStart - start crossProduct: otherDirection) / (direction crossProduct: otherDirection)))
]

{ #category : 'accessing' }
LmLayoutMetrics >> crossings [

	^ crossings
]

{ #category : 'private - measuring' }
LmLayoutMetrics >> crossingsOf: aCollectionOfRoutes [
	"Count the points where segments of different routes cross, each point once: routes sharing a trunk or running side by side on one line cross another route at one point, as the eye sees it. Segments are sorted by their left end, so each one is only compared with those starting before its right end."

	| segments points |
	segments := self segmentsOf: aCollectionOfRoutes.
	points := Set new.
	segments doWithIndex: [ :segment :index |
		| next |
		next := index + 1.
		[ next <= segments size and: [ (self leftOf: (segments at: next)) <= (self rightOf: segment) ] ] whileTrue: [
			(self does: segment cross: (segments at: next)) ifTrue: [
				points add: ((self crossingOf: segment and: (segments at: next)) roundTo: 0.01) ].
			next := next + 1 ] ].
	^ points size
]

{ #category : 'private - measuring' }
LmLayoutMetrics >> does: aSegment cross: anotherSegment [
	"Answer whether two segments of different routes cross at a point inside both; segments touching at an end, or lying on one line, do not cross."

	aSegment first = anotherSegment first ifTrue: [ ^ false ].
	^ (self is: aSegment onBothSidesOf: anotherSegment) and: [ self is: anotherSegment onBothSidesOf: aSegment ]
]

{ #category : 'private - measuring' }
LmLayoutMetrics >> drawnPointsOf: aRoute in: aResult [
	"Answer the absolute points of the polyline drawing aRoute, curves flattened."

	| offset |
	aRoute points ifEmpty: [ ^ #(  ) ].
	offset := (aResult absolutePointsOf: aRoute edge) first - aRoute points first.
	^ aRoute drawnPoints collect: [ :each | each + offset ]
]

{ #category : 'accessing' }
LmLayoutMetrics >> edgeLength [

	^ edgeLength
]

{ #category : 'private - measuring' }
LmLayoutMetrics >> is: aSegment onBothSidesOf: anotherSegment [
	"Answer whether the ends of aSegment are strictly on both sides of the line through anotherSegment."

	| direction |
	direction := anotherSegment third - anotherSegment second.
	^ (direction crossProduct: aSegment second - anotherSegment second)
	  * (direction crossProduct: aSegment third - anotherSegment second) < 0
]

{ #category : 'private - measuring' }
LmLayoutMetrics >> isTurnFrom: aVector to: anotherVector [
	"Answer whether going along aVector then anotherVector turns by more than about a thousandth of a radian."

	^ (aVector crossProduct: anotherVector) abs > (0.001 * aVector r * anotherVector r)
]

{ #category : 'private - measuring' }
LmLayoutMetrics >> leftOf: aSegment [

	^ aSegment second x min: aSegment third x
]

{ #category : 'private - measuring' }
LmLayoutMetrics >> lengthOf: aRoute [
	"Answer the length of aRoute, a sequence of points."

	| length |
	length := 0.
	aRoute overlappingPairsDo: [ :start :end | length := length + (start distanceTo: end) ].
	^ length
]

{ #category : 'measuring' }
LmLayoutMetrics >> nodeCrossingsIn: aResult [
	"Answer how many times a drawn edge passes through a node other than its ends and their containers: each pair of an edge and such a node counts once. The whole drawing is checked, curves flattened, not only the points of the routes; a route only touching a border (within a pixel) does not count."

	| boxes count |
	boxes := aResult graph nodes collect: [ :each | each -> ((aResult absoluteBoundsOf: each) insetBy: 1) ].
	count := 0.
	aResult routesDo: [ :route |
		| points allowed |
		points := self drawnPointsOf: route in: aResult.
		allowed := (self containersOf: route edge source) , (self containersOf: route edge target).
		boxes do: [ :pair |
			((allowed includes: pair key) not and: [ self polyline: points enters: pair value ]) ifTrue: [ count := count + 1 ] ] ].
	^ count
]

{ #category : 'private - measuring' }
LmLayoutMetrics >> pointsOf: aRoute in: aResult [
	"Answer the absolute points of aRoute that its drawing goes through: all of them, or only the ends of its curves when they are control points of Bezier curves, whose other points do not lie on the drawing."

	| points |
	points := aResult absolutePointsOf: aRoute edge.
	aRoute isBezier ifFalse: [ ^ points ].
	^ (1 to: points size by: 3) collect: [ :index | points at: index ]
]

{ #category : 'private - measuring' }
LmLayoutMetrics >> polyline: aSequenceOfPoints enters: aRectangle [
	"Answer whether a segment of the polyline has a point strictly inside aRectangle, checked every pixel along it."

	aSequenceOfPoints overlappingPairsDo: [ :start :end |
		((Rectangle encompassing: {
			  start.
			  end }) intersects: aRectangle) ifTrue: [
				| steps |
				steps := (start distanceTo: end) ceiling max: 1.
				0 to: steps do: [ :step |
					| point |
					point := start + (end - start * step / steps).
					(point x > aRectangle left and: [
						 point x < aRectangle right and: [ point y > aRectangle top and: [ point y < aRectangle bottom ] ] ]) ifTrue: [ ^ true ] ] ] ].
	^ false
]

{ #category : 'printing' }
LmLayoutMetrics >> print: anInteger of: aString on: aStream [
	"Print anInteger followed by aString, in the plural unless anInteger is 1."

	aStream
		print: anInteger;
		space;
		nextPutAll: aString.
	anInteger = 1 ifFalse: [ aStream nextPut: $s ]
]

{ #category : 'printing' }
LmLayoutMetrics >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		nextPutAll: self summary;
		nextPut: $)
]

{ #category : 'private - measuring' }
LmLayoutMetrics >> rightOf: aSegment [

	^ aSegment second x max: aSegment third x
]

{ #category : 'private - measuring' }
LmLayoutMetrics >> segmentsOf: aCollectionOfRoutes [
	"Answer the segments of the routes, each as an array (route index, start, end), sorted by their left end."

	| segments |
	segments := OrderedCollection new.
	aCollectionOfRoutes doWithIndex: [ :route :index |
		route overlappingPairsDo: [ :start :end |
			segments add: {
				index.
				start.
				end } ] ].
	^ segments asArray sorted: [ :a :b | (self leftOf: a) <= (self leftOf: b) ]
]

{ #category : 'initialization' }
LmLayoutMetrics >> setResult: aResult [
	"Crossings and length are measured on the drawn routes (curves flattened), bends on the route points (a curve has no corners)."

	| routes drawn |
	routes := OrderedCollection new.
	drawn := OrderedCollection new.
	aResult routesDo: [ :each |
		routes add: (self pointsOf: each in: aResult).
		drawn add: (self drawnPointsOf: each in: aResult) ].
	edgeLength := drawn inject: 0 into: [ :sum :each | sum + (self lengthOf: each) ].
	bends := routes inject: 0 into: [ :sum :each | sum + (self bendsOf: each) ].
	crossings := self crossingsOf: drawn.
	area := aResult extent x * aResult extent y
]

{ #category : 'printing' }
LmLayoutMetrics >> summary [
	"Answer one line naming each measure, as the layout studio shows it."

	^ String streamContents: [ :stream |
		  self print: crossings of: 'crossing' on: stream.
		  stream nextPutAll: ', '.
		  self print: bends of: 'bend' on: stream.
		  stream
			  nextPutAll: ', edge length ';
			  print: edgeLength rounded;
			  nextPutAll: ', area ';
			  print: area rounded ]
]
