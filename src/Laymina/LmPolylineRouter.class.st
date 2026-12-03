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

{ #category : 'private' }
LmPolylineRouter >> is: aPoint within: aRectangle [
	"Answer whether aPoint lies in aRectangle or on its border. Points are not magnitudes, so between:and: does not apply."

	^ aPoint >= aRectangle origin and: [ aPoint <= aRectangle corner ]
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
LmPolylineRouter >> waypointsOf: anEdge outsideItsContainersIn: aResult [
	"Answer the absolute waypoints of anEdge without those at its start inside its tail container and those at its end inside its head container, borders included (the bends of a layout taking the containers as clusters)."

	| hints |
	hints := (aResult absoluteWaypointsOf: anEdge) asOrderedCollection.
	anEdge clippingSource == anEdge source ifFalse: [
		| bounds |
		bounds := aResult absoluteBoundsOf: anEdge clippingSource.
		[ hints isNotEmpty and: [ self is: hints first within: bounds ] ] whileTrue: [ hints removeFirst ] ].
	anEdge clippingTarget == anEdge target ifFalse: [
		| bounds |
		bounds := aResult absoluteBoundsOf: anEdge clippingTarget.
		[ hints isNotEmpty and: [ self is: hints last within: bounds ] ] whileTrue: [ hints removeLast ] ].
	^ hints asArray
]
