"
I route an edge as `LmPolylineRouter` does, through the waypoints its layout gave, and mark its route curved: the route is drawn as a smooth curve through those points instead of straight segments (dot's splines=true). See `LmRouter`.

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

- I compute the same points as `LmPolylineRouter`; only `LmEdgeRoute>>isCurved` differs. The route keeps its points, so clipping, arrowheads, bounds and `LmLayoutMetrics` (bends count the points a curve goes through) work unchanged, and an adapter draws `LmEdgeRoute>>drawnPoints`, the curve flattened into a polyline.
- The curve is a chain of cubic Bezier segments, one between two consecutive points, with Catmull-Rom tangents (`LmEdgeRoute>>curves`): it goes through every bend, smooth at each, so a long edge of a layered layout stays close to its straight bends, between the layers. Unlike dot, which fits splines inside boxes free of nodes, it may bulge slightly around a bend.
- Loops and parallel edges come out round, as their points are curved too.

## Usage

1. Users give me to a graph (`LmGraph>>router:`) or choose `spline` as the edge routing in the studio.
2. `LmLayoutEngine>>routeEdges` asks me for the points of the edges and marks their routes curved, as `drawsCurves` answers true.
"
Class {
	#name : 'LmSplineRouter',
	#superclass : 'LmPolylineRouter',
	#category : 'Laymina-Routing',
	#package : 'Laymina',
	#tag : 'Routing'
}

{ #category : 'testing' }
LmSplineRouter >> drawsCurves [

	^ true
]
