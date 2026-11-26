"
I am a point quadtree with mass: each point carries a mass and each cell knows the total mass and the center of mass below it. `approximationsAt:theta:do:` walks me the Barnes-Hut way: a distant cell counts as one body, so computing what a point feels from n others costs about log n instead of n.

## Examples

```
LmPointQuadTree exampleApproximations
```

## Design Rationale

- Built for force layouts: aggregates are updated on insertion and the traversal answers bodies, letting the caller choose the force law.
- I cover a square one unit larger than the longest side of the given bounds, so points on the right and bottom sides are inside.
- Coincident points share a leaf below a maximum depth instead of splitting forever.
- I use Pharo `Point` and `Rectangle` with float coordinates. I am meant to move later to an external pharo-graphics package; I therefore depend on nothing else in Laymina.

## Usage

1. `bounds:` or `containing:` create me empty; `add:mass:` inserts points.
2. `LmForceLayoutStepper>>addRepulsionTo:` builds one of me per simulation step and queries it for each node.

I grow with insertions; points cannot be removed.

## Invariants and Assumptions

- Points added lie inside my bounds; others are refused with `SubscriptOutOfBounds`.
"
Class {
	#name : 'LmPointQuadTree',
	#superclass : 'Object',
	#instVars : [
		'root',
		'size'
	],
	#category : 'Laymina-Spatial',
	#package : 'Laymina',
	#tag : 'Spatial'
}

{ #category : 'instance creation' }
LmPointQuadTree class >> bounds: aRectangle [
	"Answer an empty tree for points lying in aRectangle, its right and bottom sides included: the tree covers a square one unit larger than the longest side."

	| side |
	side := (aRectangle width max: aRectangle height) + 1.
	^ self new setRoot: (LmPointQuadTreeCell bounds: (aRectangle origin extent: side @ side))
]

{ #category : 'instance creation' }
LmPointQuadTree class >> containing: aCollectionOfPoints [
	"Answer an empty tree whose bounds hold all the points of aCollectionOfPoints."

	^ self bounds: (Rectangle encompassing: aCollectionOfPoints)
]

{ #category : 'examples' }
LmPointQuadTree class >> exampleApproximations [
	"Inspect what a point of the first cluster sees with theta 0.5: its three neighbors one by one, and the far cluster as one body of mass 4."

	<example>
	| seen |
	seen := OrderedCollection new.
	self instanceTwoClusters approximationsAt: 0 @ 0 theta: 0.5 do: [ :center :mass | seen add: center -> mass ].
	^ seen inspect
]

{ #category : 'instances' }
LmPointQuadTree class >> instanceEmpty [
	"An empty tree covering 0 @ 0 to 100 @ 100."

	<sampleInstance>
	^ self bounds: (0 @ 0 extent: 100 @ 100)
]

{ #category : 'instances' }
LmPointQuadTree class >> instanceTwoClusters [
	"A tree holding a cluster of four points near the origin and another far away."

	<sampleInstance>
	| points tree |
	points := {
		          (0 @ 0).
		          (1 @ 0).
		          (0 @ 1).
		          (1 @ 1).
		          (100 @ 100).
		          (101 @ 100).
		          (100 @ 101).
		          (101 @ 101) }.
	tree := self containing: points.
	points do: [ :each | tree add: each mass: 1 ].
	^ tree
]

{ #category : 'adding' }
LmPointQuadTree >> add: aPoint mass: aNumber [
	"Add aPoint carrying aNumber of mass. aPoint must lie inside my bounds."

	(root bounds containsPoint: aPoint) ifFalse: [ ^ SubscriptOutOfBounds signal: aPoint printString , ' lies outside the tree' ].
	root add: aPoint mass: aNumber depth: 0.
	size := size + 1
]

{ #category : 'enumerating' }
LmPointQuadTree >> approximationsAt: aPoint theta: aNumber do: aBlock [
	"Barnes-Hut traversal: evaluate aBlock with a position and a mass for each group of points as seen from aPoint. A cell counts as one body when its size divided by its distance to aPoint is below aNumber; 0 visits every point. Points exactly at aPoint are skipped."

	root approximationsAt: aPoint theta: aNumber do: aBlock
]

{ #category : 'enumerating' }
LmPointQuadTree >> bodiesDo: aBlock [
	"Evaluate aBlock with each point and its mass."

	root bodiesDo: aBlock
]

{ #category : 'accessing' }
LmPointQuadTree >> bounds [

	^ root bounds
]

{ #category : 'accessing' }
LmPointQuadTree >> centerOfMass [

	^ root centerOfMass
]

{ #category : 'accessing' }
LmPointQuadTree >> mass [

	^ root mass
]

{ #category : 'initialization' }
LmPointQuadTree >> setRoot: aCell [

	root := aCell.
	size := 0
]

{ #category : 'accessing' }
LmPointQuadTree >> size [

	^ size
]
