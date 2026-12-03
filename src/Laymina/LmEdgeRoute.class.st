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
- v1 routes are polylines; curved segments are planned for a spline router.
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
		'container'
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
LmEdgeRoute >> bounds [

	^ Rectangle encompassing: points
]

{ #category : 'accessing' }
LmEdgeRoute >> container [
	"Answer the node or graph whose coordinates my points use: the deepest container holding both ends of my edge."

	^ container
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
