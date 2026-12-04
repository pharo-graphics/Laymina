"
I route edges with horizontal and vertical segments only, around the nodes in their way, in any layout (dot's `splines=ortho`). Each edge leaves its source through the middle of a side, runs at least `margin` away from the other nodes, and enters its target through the middle of a side. Among all the ways, I take the cheapest: its length plus `bendCost` for each bend. `LmOrthoSearch` finds that way for one edge. See `LmRouter` for loops.

```
   [a]       [b]       [c]          a -> c, b in the way
    |                   ^
    |  margin           |
    +-------------------+          runs under b, margin below it
```

## Examples

```
LmOrthoRouter exampleAroundANode
```

## Design Rationale

- **Any layout, not only layered ones.** `LmTaxiRouter` relies on the layout leaving the space between levels free; I search a way around the nodes, so force, grid or circle drawings get orthogonal edges too.
- **I choose the sides myself.** There is no port model yet (E15): the search starts from the four sides of the source and ends on the four sides of the target, and the cheapest pair wins.
- **The bend cost trades length for bends.** Without it, the shortest route often zigzags; with it, a route with fewer bends wins unless it is much longer.
- **Containers are not obstacles.** Only the nodes holding no other node are padded and avoided; an edge may cross the border of a container.
- **Parallel edges share their route for now.** Nudging, which gives each edge sharing a corridor its own track, is the next step (E17 step 2, second part).
- When no way exists (an end enclosed by other nodes), the edge is a straight line between the borders of its ends.

## Usage

1. Users give me to a graph (`LmGraph>>router:`) or choose `ortho` as the edge routing in the studio.
2. `LmLayoutEngine>>routeEdges` asks me for the points of the edges (`routeEdges:in:`); my routes are polylines.

## Implementation Notes

- `routeEdges:in:` pads the bounds of the nodes once and keeps them in `boxes` while the edges are routed; each edge then runs one `LmOrthoSearch` over the boxes outside its ends.
- The search answers every grid point it passes; I drop the straight ones (`withoutStraightPoints:`), so `LmLayoutMetrics` counts only real bends.
"
Class {
	#name : 'LmOrthoRouter',
	#superclass : 'LmRouter',
	#instVars : [
		'margin',
		'bendCost',
		'boxes'
	],
	#category : 'Laymina-Routing',
	#package : 'Laymina',
	#tag : 'Routing'
}

{ #category : 'examples' }
LmOrthoRouter class >> exampleAroundANode [
	"Inspect the route from a to c, three nodes in a row: it leaves a through its bottom, runs under b, and enters c through its bottom."

	<example>
	| graph result |
	graph := LmGraph new.
	graph layout: (LmHorizontalLineLayout new
		 gap: 60;
		 yourself).
	graph router: self instanceDefault.
	graph nodes: #( #a #b #c ) extent: [ :each | 30 @ 20 ].
	graph addEdgeFromModel: #a toModel: #c.
	result := graph computeLayout.
	^ (result absolutePointsOf: graph edges first) inspect
]

{ #category : 'accessing' }
LmOrthoRouter >> bendCost [

	^ bendCost
]

{ #category : 'accessing' }
LmOrthoRouter >> bendCost: aNumber [
	"Set the length a route is ready to add to save one bend."

	bendCost := aNumber
]

{ #category : 'initialization' }
LmOrthoRouter >> initialize [

	super initialize.
	margin := 10.
	bendCost := 30
]

{ #category : 'accessing' }
LmOrthoRouter >> margin [

	^ margin
]

{ #category : 'accessing' }
LmOrthoRouter >> margin: aNumber [
	"Set how far routes keep from the nodes they go around, and how far they run straight out of a node before turning."

	margin := aNumber
]

{ #category : 'private' }
LmOrthoRouter >> obstaclesFor: anEdge around: anArrayOfRectangles [
	"Answer the padded boxes anEdge goes around: those of the nodes outside its ends, and its two ends themselves, so that it leaves and enters them only through a side."

	| ends |
	ends := {
		        anEdge clippingSource.
		        anEdge clippingTarget }.
	^ ((boxes keys reject: [ :node | ends anySatisfy: [ :end | node == end or: [ node isInside: end ] ] ])
		   collect: [ :each | boxes at: each ]
		   as: OrderedCollection) , (anArrayOfRectangles collect: [ :each | each expandBy: margin ])
]

{ #category : 'routing' }
LmOrthoRouter >> pointsOf: anEdge in: aResult [
	"Answer the cheapest orthogonal route around the other nodes, or a straight line when they leave no way."

	| source target path |
	source := aResult absoluteBoundsOf: anEdge clippingSource.
	target := aResult absoluteBoundsOf: anEdge clippingTarget.
	path := LmOrthoSearch new
		        margin: margin;
		        bendCost: bendCost;
		        obstacles: (self obstaclesFor: anEdge around: {
			         source.
			         target });
		        pathFrom: source to: target.
	path ifNil: [
		^ {
			  (self clip: source toward: target floatCenter).
			  (self clip: target toward: source floatCenter) } ].
	^ self withoutStraightPoints: path
]

{ #category : 'private' }
LmOrthoRouter >> pointsOf: anEdge offset: aVector in: aResult [
	"Parallel edges take the same route for now; nudging will give each its own track."

	^ self pointsOf: anEdge in: aResult
]

{ #category : 'routing' }
LmOrthoRouter >> routeEdges: aCollection in: aResult [
	"Pad the bounds of every node that holds no other node; routes go around these boxes."

	| containers |
	containers := (aResult graph nodes collect: [ :each | each parent ]) asIdentitySet.
	boxes := IdentityDictionary new.
	aResult graph nodes do: [ :each |
		(containers includes: each) ifFalse: [ boxes at: each put: ((aResult absoluteBoundsOf: each) expandBy: margin) ] ].
	^ super routeEdges: aCollection in: aResult
]
