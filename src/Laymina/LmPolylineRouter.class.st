"
I route an edge through the waypoints its layout gave (such as the bends of `LmSugiyamaLayout`), clipping the first and last segments to the node bounds; without waypoints I route like `LmStraightRouter`. Parallel edges are fanned and ignore waypoints. See `LmRouter`.

## Examples

```
LmPolylineRouter exampleLongEdge
```
"
Class {
	#name : 'LmPolylineRouter',
	#superclass : 'LmStraightRouter',
	#category : 'Laymina-Routing',
	#package : 'Laymina',
	#tag : 'Routing'
}

{ #category : 'examples' }
LmPolylineRouter class >> exampleLongEdge [
	"Inspect the route of an edge skipping a layer of a layered layout: it bends through the skipped layer."

	<example>
	| graph result |
	graph := LmGraph new.
	graph layout: LmSugiyamaLayout new.
	graph router: self instanceDefault.
	graph nodes: #( #a #b #c ) extent: [ :each | 30 @ 20 ].
	#( #( #a #b ) #( #b #c ) #( #a #c ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	result := graph computeLayout.
	^ (result routeOf: graph edges last) inspect
]

{ #category : 'routing' }
LmPolylineRouter >> pointsOf: anEdge in: aResult [
	"Answer a polyline through the waypoints the layout gave, clipped to the bounds of both ends (or of their containers, see LmEdge>>clippingSource); a straight segment when there is no waypoint."

	| hints |
	hints := aResult absoluteWaypointsOf: anEdge.
	hints ifEmpty: [ ^ super pointsOf: anEdge in: aResult ].
	^ (OrderedCollection with: (self sourcePointOf: anEdge toward: hints first in: aResult))
		  addAll: hints;
		  add: (self targetPointOf: anEdge toward: hints last in: aResult);
		  asArray
]
