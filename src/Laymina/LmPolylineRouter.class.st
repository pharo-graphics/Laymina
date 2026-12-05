"
I route an edge through the waypoints its layout gave (such as the bends of `LmSugiyamaLayout`), clipping the first and last segments to the node bounds; without waypoints I route like `LmStraightRouter`. Parallel edges are fanned and ignore waypoints. See `LmRouter`.

## Examples

```
LmPolylineRouter exampleLongEdge
```

## Design Rationale

- An edge with a head (or tail) container stops at the border of that container (`LmEdge>>headContainer:`). When its waypoints lie inside the container, as the bends of a layout taking the container as a cluster do, I leave them out, borders included (`waypointsOf:outsideItsContainersIn:`), so the route does not enter it:

```
          +---+                      +---+
          | a |                      | a |
          +---+                      +---+
            |                          |
   +-B------|--------+        +-B------v--------+
   |        * bend   |        |                 |
   |        |        |        |                 |
   |      +-v-+      |        |      +---+      |
   |      | d |      |        |      | d |      |
   |      +---+      |        |      +---+      |
   +-----------------+        +-----------------+
   without a head container   head container B: the bend
                              inside B is left out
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
	"Answer a polyline through the waypoints the layout gave, clipped to the bounds of both ends (or of their containers, see LmEdge>>clippingSource); a straight segment when there is no waypoint. Waypoints inside the tail or head container are left out, so the route stops at its border."

	| hints |
	hints := self waypointsOf: anEdge outsideItsContainersIn: aResult.
	hints ifEmpty: [ ^ super pointsOf: anEdge in: aResult ].
	^ (OrderedCollection with: (self sourcePointOf: anEdge toward: hints first in: aResult))
		  addAll: hints;
		  add: (self targetPointOf: anEdge toward: hints last in: aResult);
		  asArray
]

{ #category : 'private' }
LmPolylineRouter >> pointsOf: anEdge offset: aVector in: aResult [
	"Answer the route of anEdge in a bundle of parallel edges, moved sideways by aVector. When the layout gave it bends, every bend is moved along its layer (see shiftOf:in:) and the ends are clipped toward the moved bends (from its node centers, or from the centers moved alike with #spread; with #shared, the ends of the unmoved route), so the edges of the bundle run side by side in lanes, through the same layers, without a step. Without bends, see LmRouter."

	| hints shift moved start end |
	hints := self waypointsOf: anEdge outsideItsContainersIn: aResult.
	(hints isEmpty or: [ aVector isZero ]) ifTrue: [ ^ super pointsOf: anEdge offset: aVector in: aResult ].
	shift := self shiftOf: aVector in: aResult.
	moved := hints collect: [ :each | each + shift ].
	parallelEnds = #shared
		ifTrue: [
			start := self sourcePointOf: anEdge toward: hints first in: aResult.
			end := self targetPointOf: anEdge toward: hints last in: aResult ]
		ifFalse: [
			| centerShift |
			centerShift := parallelEnds = #spread
				               ifTrue: [ shift ]
				               ifFalse: [ 0 @ 0 ].
			start := self
				         clip: (aResult absoluteBoundsOf: anEdge clippingSource)
				         from: (aResult absoluteBoundsOf: anEdge source) floatCenter + centerShift
				         toward: moved first.
			end := self
				       clip: (aResult absoluteBoundsOf: anEdge clippingTarget)
				       from: (aResult absoluteBoundsOf: anEdge target) floatCenter + centerShift
				       toward: moved last ].
	^ (OrderedCollection with: start)
		  addAll: moved;
		  add: end;
		  asArray
]

{ #category : 'private' }
LmPolylineRouter >> shiftOf: aVector in: aResult [
	"Answer how far the bends of an edge in a bundle move for the sideways offset aVector: as far, along the layers of a layered layout (horizontally when layers are rows), on the side aVector points to, so that bends stay in their layer; aVector itself otherwise."

	| axis across sign |
	axis := aResult graph layout layerAxis.
	axis ifNil: [ ^ aVector ].
	across := axis y @ axis x.
	sign := (aVector dotProduct: across) < 0
		        ifTrue: [ -1 ]
		        ifFalse: [ 1 ].
	^ across * aVector r * sign
]
