"
I route an edge as `LmPolylineRouter` does, through the waypoints its layout gave, then answer the control points of a smooth curve through them: the route is drawn as that curve instead of straight segments (dot's splines=true). See `LmRouter`.

```
   polyline router            spline router
       [a]                        [a]
        |                          |
        *  bend                     )
         \                         (
          *  bend                    )
          |                          |
         [b]                        [b]
```

## Examples

```
LmSplineRouter exampleLongEdge
```

## Design Rationale

- I start from the points of `LmPolylineRouter` and answer a Bezier route (`drawsBezierCurves`): between two consecutive points, a cubic curve whose control points leave and reach them along the layer axis of the layout (`LmLayout>>layerAxis`; the longer side of the segment for layouts without layers). Its control points lie in the box of the polyline segment, so the curve does too: it does not swing toward the neighbors of a bend, and it crosses each layer gap as the polyline does.
- Catmull-Rom tangents (`LmEdgeRoute>>curves` for routes merely curved), used before, bulged sideways between bends: on the package sample they left those boxes, entered more nodes and crossed more (88 crossings against 67 for polylines, now 86; concentrated 82, now 61). dot goes further, fitting curves in corridors free of nodes; edges leaving the side of a node can still cross a neighbor, as polylines do.
- An adapter draws `LmEdgeRoute>>drawnPoints`, the curve flattened into a polyline; `LmLayoutMetrics` measures the curve on its points through the bends.
- Loops and parallel edges come out round, as their points are curved too.

## Usage

1. Users give me to a graph (`LmGraph>>router:`) or choose `spline` as the edge routing in the studio.
2. `LmLayoutEngine>>routeEdges` asks me for the points of the edges and marks their routes curved and Bezier, as `drawsCurves` and `drawsBezierCurves` answer true.
"
Class {
	#name : 'LmSplineRouter',
	#superclass : 'LmPolylineRouter',
	#category : 'Laymina-Routing',
	#package : 'Laymina',
	#tag : 'Routing'
}

{ #category : 'private' }
LmSplineRouter >> axisFrom: aStart to: anEnd in: aResult [
	"Answer 0 @ 1 when the curve from aStart to anEnd should leave and arrive vertically, 1 @ 0 horizontally: across the layers of a layered layout, otherwise along the longer side of the segment."

	^ aResult graph layout layerAxis ifNil: [
		  (anEnd - aStart) y abs >= (anEnd - aStart) x abs
			  ifTrue: [ 0 @ 1 ]
			  ifFalse: [ 1 @ 0 ] ]
]

{ #category : 'private' }
LmSplineRouter >> bezierThrough: aPolyline in: aResult [
	"Answer the control points of a smooth curve through the points of aPolyline: between two consecutive points, a cubic Bezier curve leaving and reaching them along the layer direction of the layout (see axisFrom:to:in:), so the curve stays in the box of that polyline segment, crosses the layers as the polyline does and does not swing toward the neighbors of the bends. In a layered layout a single segment is curved too: S-curves across the same layer gap cross each other where their straight segments do, a straight segment would cross the bulge of its curved neighbors. Elsewhere a single segment stays two points."

	| curve |
	aPolyline size < 2 ifTrue: [ ^ aPolyline ].
	(aPolyline size = 2 and: [ (self isLayered: aResult) not ]) ifTrue: [ ^ aPolyline ].
	curve := OrderedCollection with: aPolyline first.
	aPolyline overlappingPairsDo: [ :start :end |
		| half |
		half := (self axisFrom: start to: end in: aResult) * (end - start) / 2.
		curve
			add: start + half;
			add: end - half;
			add: end ].
	^ curve asArray
]

{ #category : 'testing' }
LmSplineRouter >> drawsBezierCurves [

	^ true
]

{ #category : 'testing' }
LmSplineRouter >> drawsCurves [

	^ true
]

{ #category : 'private' }
LmSplineRouter >> isLayered: aResult [
	"Answer whether the layout of aResult places nodes in layers, so curves leave and reach their ends across the layers."

	^ aResult graph layout layerAxis isNotNil
]

{ #category : 'routing' }
LmSplineRouter >> pointsOf: anEdge in: aResult [
	"Answer the control points of a smooth curve through the points of the polyline route of anEdge (see bezierThrough:in:)."

	^ self bezierThrough: (super pointsOf: anEdge in: aResult) in: aResult
]

{ #category : 'private' }
LmSplineRouter >> pointsOf: anEdge offset: aVector in: aResult [
	"Answer the control points of a smooth curve through the route of anEdge in a bundle of parallel edges, moved sideways by aVector. An edge not moved is routed alone (pointsOf:in:), already as a curve. In a layered layout, an edge whose own route is one curve stays one curve across the layer gap, its control points moved so that it goes through the middle of the moved route: broken at that middle point, its two halves would cross the curves of the neighboring edges."

	| moved alone shift |
	aVector isZero ifTrue: [ ^ self pointsOf: anEdge in: aResult ].
	moved := super pointsOf: anEdge offset: aVector in: aResult.
	alone := self pointsOf: anEdge in: aResult.
	((self isLayered: aResult) and: [ moved size = 3 and: [ alone size = 4 ] ]) ifFalse: [ ^ self bezierThrough: moved in: aResult ].
	shift := moved second - (moved first + moved last / 2) * 4 / 3.
	^ {
		  moved first.
		  (alone second + shift).
		  (alone third + shift).
		  moved last }
]
