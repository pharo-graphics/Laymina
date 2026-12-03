"
I draw the edges of a level as a tree where the children of each node are on a ring around it and each subtree fits in a circle of its own, a balloon (GraphDrawing and Prefuse's balloon tree). Unlike `LmRadialTreeLayout`, which puts each depth on one ring around the root, the rings are local: a subtree keeps its shape wherever it goes. See `LmForestLayout` for how a graph that is not a tree is cut into a spanning forest.

```
            c1   c2               each subtree fits in its own
              \ /                 circle, its children on a
       c6 -- [p] -- c3            ring around its root:
              / \
            c5   c4 -- (g1 g2)    c4 carries its own balloon
```

## Examples

```
LmBalloonTreeLayout exampleCollectionHierarchy.
LmBlocGraphBuilder exampleBalloonTree.
LmBlocGraphBuilder exampleBalloonTreeLarge
```

## Design Rationale

- **Circles, not boxes.** A subtree is enclosed in a circle, and a node in the circle around its box, so subtrees can turn to any angle around their parent without their rectangles getting in the way. The price is room: a wide label takes a circle as wide as it.
- **One ring per node.** The children of a node share a ring, as large as its largest subtree needs; small subtrees are then far from their parent. Rings of different radii per child would be tighter but would need a check of every pair of siblings.
- **The side of the parent is left free.** The children of a node other than a single root take `parentAngle` less than the full circle, centered away from the parent, so that the edge from the parent reaches the node without crossing its subtrees.
- **Several roots** are put around the center as if they were the children of an invisible root.

## Usage

1. Users create me (`LmBalloonTreeLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, after those of `LmForestLayout`:
	- `nodeGap` (10): smallest space between the circles of two siblings, and between a node and the circles of its children.
	- `minimumRadius` (0): smallest radius of a ring.
	- `parentAngle` (60): angle in degrees left free on the side of the parent.
	- `startAngle` (-90): direction in degrees of the middle of the children of the root (or of the roots); -90 is the top.
3. `place:` hands the work to an `LmBalloonTreeRun`; I keep no state between two calls.

## Implementation Notes

See `LmBalloonTreeRun`: subtree radii bottom-up, then sectors top-down. Costs: linear in the nodes, times the 40 steps of the binary search of each ring.

## Invariants and Assumptions

- No two node boxes overlap: sibling circles are apart, and each circle encloses its subtree.
- A single root is at the origin.
"
Class {
	#name : 'LmBalloonTreeLayout',
	#superclass : 'LmForestLayout',
	#instVars : [
		'nodeGap',
		'minimumRadius',
		'startAngle',
		'parentAngle'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmBalloonTreeLayout class >> description [

	^ 'Draws the edges as a tree where the children of each node are on a ring around it, and each subtree fits in a circle of its own (a balloon). The ring of a node grows until the circles of its subtrees fit without overlapping, leaving free the side of its parent. A graph that is not a tree is cut into a spanning forest; several roots are put around the center.'
]

{ #category : 'instances' }
LmBalloonTreeLayout class >> instanceRoomy [
	"A balloon tree layout with 30 between sibling circles and rings of at least 60."

	<sampleInstance>
	^ self new
		  nodeGap: 30;
		  minimumRadius: 60;
		  yourself
]

{ #category : 'describing' }
LmBalloonTreeLayout class >> layoutName [

	^ 'Balloon tree'
]

{ #category : 'describing' }
LmBalloonTreeLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #nodeGap)
		label: 'Node gap';
		default: 10;
		minimum: 0;
		help: 'Smallest space between the circles of two sibling subtrees, and between a node and the circles of its children.'.
	(aBuilder number: #minimumRadius)
		label: 'Minimum radius';
		default: 0;
		minimum: 0;
		help: 'Smallest radius of the ring of children around a node.'.
	(aBuilder number: #parentAngle)
		label: 'Parent angle';
		default: 60;
		minimum: 0;
		maximum: 300;
		help: 'Angle in degrees, around a node, left free of children on the side of its parent, where the edge to the parent comes in.'.
	(aBuilder number: #startAngle)
		label: 'Start angle';
		default: -90;
		help:
			'Angle in degrees of the middle of the children of the root, or of several roots, before the first one goes; -90 is the top.'
]

{ #category : 'initialization' }
LmBalloonTreeLayout >> initialize [

	super initialize.
	nodeGap := 10.
	minimumRadius := 0.
	parentAngle := 60.
	startAngle := -90
]

{ #category : 'accessing' }
LmBalloonTreeLayout >> minimumRadius [

	^ minimumRadius
]

{ #category : 'accessing' }
LmBalloonTreeLayout >> minimumRadius: aNumber [

	minimumRadius := aNumber
]

{ #category : 'accessing' }
LmBalloonTreeLayout >> nodeGap [

	^ nodeGap
]

{ #category : 'accessing' }
LmBalloonTreeLayout >> nodeGap: aNumber [

	nodeGap := aNumber
]

{ #category : 'accessing' }
LmBalloonTreeLayout >> parentAngle [

	^ parentAngle
]

{ #category : 'accessing' }
LmBalloonTreeLayout >> parentAngle: aNumber [

	parentAngle := aNumber
]

{ #category : 'placing' }
LmBalloonTreeLayout >> place: aLevel [
	"Put each subtree of the spanning forest of aLevel in a circle on the ring of its parent."

	^ (LmBalloonTreeRun new setLayout: self forest: (self forestOf: aLevel)) placement
]

{ #category : 'accessing' }
LmBalloonTreeLayout >> startAngle [

	^ startAngle
]

{ #category : 'accessing' }
LmBalloonTreeLayout >> startAngle: aNumber [

	startAngle := aNumber
]
