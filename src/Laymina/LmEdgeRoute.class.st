"
I am the route of an `LmEdge`: the points of a polyline from its source to its target, expressed in the coordinates of my container, the deepest node (or the graph) holding both ends.

```
   container P (deepest holding both ends)
   +-P--------------------+
   |  [a]                 |    points relative to the top-left of P:
   |   *-----*            |    (10 @ 20) (40 @ 20) (40 @ 60)
   |         |            |
   |        [b]           |
   +----------------------+
```

## Examples

```
LmEdgeRoute instanceAcrossPackages
```

## Design Rationale

- Using the coordinates of the common container lets a toolkit put the edge element inside that container's element, so it moves with it.
- I am drawn as straight segments, or as a curve when `curved:` is true: through my points (Catmull-Rom tangents, `LmSplineRouter`), or, when `bezier:` is true too, with my points as the control points of cubic Bezier segments sharing their ends (`LmLinkRouter`).

```
   curved through the points          Bezier control points (4 for one segment)
   *.                                  start *        * c1
     '-.       .-*                            \_      :
         '-*-'                                 '-.__:__   * c2
   every point is on the curve                         '--> * end
```
- I answer `endDirection`, the unit vector along my last segment of some length, so that a toolkit can draw an arrowhead at my target without knowing how I was routed (`LmBlocGraphBuilder>>placeArrowhead:of:along:`). A route whose points are all the same answers 0 @ 0, and gets no arrowhead.

## Usage

`LmLayoutEngine>>routeEdges` creates me from the points an `LmRouter` answers; `LmLayoutResult>>routeOf:` answers me. I am immutable.
"
Class {
	#name : 'LmEdgeRoute',
	#superclass : 'Object',
	#instVars : [
		'edge',
		'points',
		'container',
		'curved',
		'bezier'
	],
	#category : 'Laymina-Result',
	#package : 'Laymina',
	#tag : 'Result'
}

{ #category : 'instance creation' }
LmEdgeRoute class >> edge: anEdge points: aSequence container: aContainer [
	"Answer the route of anEdge through aSequence of points expressed in the coordinates of aContainer."

	^ self new setEdge: anEdge points: aSequence container: aContainer
]

{ #category : 'instances' }
LmEdgeRoute class >> instanceAcrossPackages [
	"The route of an edge joining classes of two packages: it lives in the coordinates of the graph."

	<sampleInstance>
	| graph |
	graph := LmGraph instanceNestedPackages.
	^ graph computeLayout routeOf: graph edges first
]

{ #category : 'accessing' }
LmEdgeRoute >> bezier: aBoolean [
	"Take my points as the control points of cubic Bezier segments, the last point of one being the first of the next (first, two control points, end, two control points, end...), instead of points my curve goes through."

	bezier := aBoolean
]

{ #category : 'accessing' }
LmEdgeRoute >> bounds [
	"Answer the rectangle holding my drawing, my curve included when I am curved."

	^ Rectangle encompassing: self drawnPoints
]

{ #category : 'accessing' }
LmEdgeRoute >> container [
	"Answer the node or graph whose coordinates my points use: the deepest container holding both ends of my edge."

	^ container
]

{ #category : 'accessing' }
LmEdgeRoute >> curved: aBoolean [
	"Draw me as a curve through my points (see curves) rather than as straight segments."

	curved := aBoolean
]

{ #category : 'accessing' }
LmEdgeRoute >> curves [
	"Answer the cubic Bezier segments of my curve, each as its four control points. When I am a Bezier route, they are my points taken four by four, sharing their ends. Otherwise there is one per pair of consecutive points, with the tangents of a Catmull-Rom spline: at a point, parallel to the line joining its two neighbors, so the curve goes through every point and turns smoothly there; at my ends, along my first and last segments."

	self isBezier ifTrue: [ ^ (1 to: points size - 3 by: 3) collect: [ :index | points copyFrom: index to: index + 3 ] ].
	^ (1 to: points size - 1) collect: [ :index |
		  | previous start end next |
		  start := points at: index.
		  end := points at: index + 1.
		  previous := points at: (index - 1 max: 1).
		  next := points at: (index + 2 min: points size).
		  {
			  start.
			  (start + (end - previous / 6)).
			  (end - (next - start / 6)).
			  end } ]
]

{ #category : 'accessing' }
LmEdgeRoute >> drawnPoints [
	"Answer the points a polyline goes through to draw me: my points when I am not curved or have only two, otherwise each of my curves flattened in steps of about four pixels, my points included."

	| drawn |
	(self isCurved and: [ points size > 2 ]) ifFalse: [ ^ points ].
	drawn := OrderedCollection with: points first.
	self curves do: [ :each |
		| steps |
		steps := ((each first distanceTo: each second) + (each second distanceTo: each third) + (each third distanceTo: each fourth) / 4)
			         ceiling min: 32 max: 2.
		1 to: steps - 1 do: [ :step | drawn add: (self pointOf: each at: step / steps) ].
		drawn add: each fourth ].
	^ drawn asArray
]

{ #category : 'accessing' }
LmEdgeRoute >> edge [

	^ edge
]

{ #category : 'accessing' }
LmEdgeRoute >> endDirection [
	"Answer the direction in which I reach my end point, as a vector of length 1 along my last segment of some length (for an arrowhead); 0 @ 0 when all my points are the same."

	points size to: 2 by: -1 do: [ :index |
		| vector |
		vector := (points at: index) - (points at: index - 1).
		vector isZero ifFalse: [ ^ vector / vector r asFloat ] ].
	^ 0 @ 0
]

{ #category : 'accessing' }
LmEdgeRoute >> endPoint [

	^ points last
]

{ #category : 'testing' }
LmEdgeRoute >> isBezier [

	^ bezier ifNil: [ false ]
]

{ #category : 'testing' }
LmEdgeRoute >> isCurved [

	^ curved ifNil: [ false ]
]

{ #category : 'accessing' }
LmEdgeRoute >> labelBounds [
	"Answer the box of the label of my edge, centered on labelCenter, in the coordinates of my container; nil when my edge has no label."

	edge hasLabel ifFalse: [ ^ nil ].
	^ self labelCenter - (edge labelExtent / 2) extent: edge labelExtent
]

{ #category : 'accessing' }
LmEdgeRoute >> labelCenter [
	"Answer where the label of my edge goes: my middle point when I have an odd number of points, otherwise midway on my middle segment. A layered layout puts the bend that keeps room for the label there."

	| middle |
	middle := points size + 1 // 2.
	points size odd ifTrue: [ ^ points at: middle ].
	^ (points at: middle) + (points at: middle + 1) / 2
]

{ #category : 'private' }
LmEdgeRoute >> pointOf: aCurve at: aNumber [
	"Answer the point of aCurve, four control points, at the parameter aNumber from 0 to 1."

	| u |
	u := 1 - aNumber.
	^ aCurve first * (u * u * u) + (aCurve second * (3 * u * u * aNumber)) + (aCurve third * (3 * u * aNumber * aNumber))
	  + (aCurve fourth * (aNumber * aNumber * aNumber))
]

{ #category : 'accessing' }
LmEdgeRoute >> points [

	^ points
]

{ #category : 'printing' }
LmEdgeRoute >> printOn: aStream [

	aStream nextPutAll: 'LmEdgeRoute'.
	points asArray printOn: aStream
]

{ #category : 'initialization' }
LmEdgeRoute >> setEdge: anEdge points: aSequence container: aContainer [

	edge := anEdge.
	points := aSequence asArray.
	container := aContainer
]

{ #category : 'accessing' }
LmEdgeRoute >> startPoint [

	^ points first
]

{ #category : 'converting' }
LmEdgeRoute >> translatedBy: aPoint [
	"Answer a copy of me with my points moved by aPoint."

	^ (self class edge: edge points: (points collect: [ :each | each + aPoint ]) container: container)
		  curved: self isCurved;
		  bezier: self isBezier;
		  yourself
]
