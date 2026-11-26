"
I route an edge as the segment joining the centers of its nodes, clipped to their bounds; I ignore waypoints. I am the default router of a graph. See `LmRouter`.

## Examples

```
LmStraightRouter exampleLoopsAndParallelEdges
```
"
Class {
	#name : 'LmStraightRouter',
	#superclass : 'LmRouter',
	#category : 'Laymina-Routing',
	#package : 'Laymina',
	#tag : 'Routing'
}

{ #category : 'routing' }
LmStraightRouter >> pointsOf: anEdge in: aResult [
	"Answer the segment joining the centers of both nodes, clipped to their bounds."

	| sourceBounds targetBounds |
	sourceBounds := aResult absoluteBoundsOf: anEdge source.
	targetBounds := aResult absoluteBoundsOf: anEdge target.
	^ {
		  (self clip: sourceBounds toward: targetBounds floatCenter).
		  (self clip: targetBounds toward: sourceBounds floatCenter) }
]
