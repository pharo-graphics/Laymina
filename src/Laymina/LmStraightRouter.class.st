"
I route an edge as the segment joining the centers of its nodes, clipped to their bounds; I ignore waypoints. I am the default router of a graph. See `LmRouter`.

```
   +---+                     segment from center to center,
   | a *---+                 clipped at both borders;
   +---+    \   +---+        waypoints ignored
             +--* b |
                +---+
```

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
	"Answer the segment joining the centers of both nodes, clipped to their bounds (or to those of their containers, see LmEdge>>clippingSource)."

	| sourceCenter targetCenter |
	sourceCenter := (aResult absoluteBoundsOf: anEdge source) floatCenter.
	targetCenter := (aResult absoluteBoundsOf: anEdge target) floatCenter.
	^ {
		  (self sourcePointOf: anEdge toward: targetCenter in: aResult).
		  (self targetPointOf: anEdge toward: sourceCenter in: aResult) }
]
