"
I lay out the edges of a level as a tidy tree (Reingold-Tilford): each parent is centered over its children, and neighbor subtrees are packed as close as their outlines allow. Nodes may have any size. See `LmLayout` for what all layouts share.

```
                [r]                   a parent centered over
          +------+------+             its children; subtrees
         [a]           [b]            packed as close as their
       +--+--+          |             outlines allow; levels
      [x]   [y]        [z]            aligned (orientation
                                      #topDown shown)
```

## Examples

```
LmTreeLayout exampleCollectionHierarchy.
LmTreeLayout exampleNotATree.
LmTreeLayout exampleLeftRight.
LmTreeLayout exampleDeepestParents.
LmTreeLayout exampleSortedChildren
```

`LmBlocGraphBuilder exampleTree`, `LmBlocGraphBuilder exampleTreeLeftRightLarge`, `LmBlocGraphBuilder exampleTreeDeepestParentsLarge` and `LmBlocGraphBuilder exampleTreeSortedChildren` (package `Laymina-Bloc`) show the drawings.

## Design Rationale

- **Any graph is accepted.** I keep a spanning forest and draw it; the other edges (a second parent, an edge closing a cycle, a loop, a parallel edge) do not move any node but are still routed. A graph without edges gives one tree per node, side by side.
- **Outlines instead of a grid.** Subtrees are compared through their contours, so a narrow subtree can slide under the wide part of its neighbor and nodes of different sizes need no fixed cell.
- **One direction of work.** The computation speaks of breadth (along a level) and depth (from the roots); `orientation` only maps them to x and y at the end. This is why `horizontalGap` is the gap between siblings and `verticalGap` the gap between levels in every orientation: with `#leftRight` the first one is vertical on screen.
- **Deterministic.** Roots and children follow the order of the nodes and edges in the graph, or the order of `childrenSortBlock:` (see `LmForestLayout`); nothing is reordered to make the tree narrower.
- **Limits.** Packing goes from left to right: a small subtree between two large ones is pushed against its left neighbor instead of being spread evenly (Walker's extension does that). With the default `parents` choice, which parent a node keeps depends on the insertion order of the edges.

## Usage

1. Users create me (`LmTreeLayout new`), set parameters and give me to a container with `LmNodeContainer>>layout:`.
2. My parameters, described by `parameters`:
	- `orientation`: where the roots are, `#topDown` (default), `#bottomUp`, `#leftRight` or `#rightLeft`.
	- `horizontalGap` (20): smallest space between two neighbor subtrees, at every level they share.
	- `verticalGap` (40): space between two levels.
	- `parents` (`#first`), inherited from `LmForestLayout`: a node hangs under the first predecessor reaching it, or under its deepest one (`#deepest`).
	- `childrenSortBlock:`, also from `LmForestLayout` but not a parameter: the order of roots and siblings, by comparing their models.
3. `place:` creates an `LmTreeLayoutRun`, which holds the state of the computation for one level; I keep none, so one instance can serve many containers.

## Implementation Notes

The computation of `LmTreeLayoutRun`, for one level:

1. **Spanning forest** (`buildForest`, through `LmForestLayout>>forestOf:` and `LmSpanningForest`): the roots are the nodes without predecessor, in level order, followed by the first node of each part not reached yet (a cycle without entry). From each root, a depth-first walk follows the successors in edge order; a node becomes the child of the first node that reaches it. With `parents: #deepest`, a node is the child of its predecessor on the deepest layer instead, and `childrenSortBlock:` reorders roots and siblings. `LmClusterTreeLayout` and `LmRadialTreeLayout` use the same forest.
2. **Level thickness** (`computeDepthSizes`): each level of the tree is as thick as its thickest node, measured along the depth.
3. **Contours, bottom-up** (`contourOf:`): the contour of a subtree lists, for each level below its root, the interval (start @ end) the subtree covers along the breadth. A leaf has a single interval, its own breadth. For a parent, the contours of its children are packed from left to right (`pack:`): each child is shifted to the smallest offset that keeps `horizontalGap` from the merged contour of its left siblings at every level both have. The parent is centered between the centers of its first and last child, and its contour is its own interval followed by the merged contour of its children.
4. **Roots** are packed exactly as siblings are, which lays out a forest without a separate component packing.
5. **Positions, top-down** (`place:with:`): offsets are stored relative to the parent and summed from the roots, so shifting a subtree during packing costs nothing. Along the depth, each node is centered in the thickness of its level; `orientation` then maps breadth and depth to x and y.

Costs: each packing compares contours level by level, so a layout costs at most the number of nodes times the height of the tree, and is linear for shallow trees. The walk is recursive: very deep trees use a deep stack.

References: E. Reingold, J. Tilford, Tidier drawings of trees, 1981; J. Walker, A node-positioning algorithm for general trees, 1990.

## Invariants and Assumptions

- Every node is placed exactly once, under a single parent.
- At every level they share, two neighbor subtrees are at least `horizontalGap` apart; nodes of a level never overlap.
"
Class {
	#name : 'LmTreeLayout',
	#superclass : 'LmForestLayout',
	#instVars : [
		'horizontalGap',
		'verticalGap',
		'orientation'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmTreeLayout class >> description [

	^ 'Draws the edges as a tidy tree (Reingold-Tilford): each parent is centered over its children and neighbor subtrees are packed as close as their outlines allow, level by level. A graph that is not a tree is cut into a spanning forest; several roots give trees side by side. The orientation puts the roots at the top, bottom, left or right.'
]

{ #category : 'examples' }
LmTreeLayout class >> exampleLeftRight [
	"Inspect the same graph laid out with the roots on the left: siblings are stacked vertically, levels are columns."

	<example>
	| graph |
	graph := self notATreeSample graph.
	graph layout: self instanceLeftRight.
	^ graph computeLayout inspect
]

{ #category : 'examples' }
LmTreeLayout class >> exampleNotATree [
	"Inspect the layout of a graph that is not a tree: #d stays under #b, its first parent; the edge #e to #b closing a cycle and the loop on #c do not move nodes; #x and #y form a second tree beside the first."

	<example>
	| graph |
	graph := self notATreeSample graph.
	graph layout: self instanceDefault.
	^ graph computeLayout inspect
]

{ #category : 'instances' }
LmTreeLayout class >> instanceLeftRight [
	"A tree growing from the left to the right, with tight gaps."

	<sampleInstance>
	^ self new
		  orientation: #leftRight;
		  horizontalGap: 5;
		  verticalGap: 30;
		  yourself
]

{ #category : 'describing' }
LmTreeLayout class >> layoutName [

	^ 'Tree'
]

{ #category : 'describing' }
LmTreeLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder number: #horizontalGap)
		label: 'Sibling gap';
		default: 20;
		minimum: 0;
		help: 'Space between two neighbor subtrees.'.
	(aBuilder number: #verticalGap)
		label: 'Level gap';
		default: 40;
		minimum: 0;
		help: 'Space between a parent and its children.'.
	(aBuilder choice: #orientation)
		label: 'Orientation';
		choices: #( #topDown #bottomUp #leftRight #rightLeft );
		default: #topDown;
		help: 'Where the roots are, and toward which side the tree grows.'
]

{ #category : 'samples' }
LmTreeLayout class >> sampleLeftRightTree [

	<layoutSample>
	^ self newSample
		  name: 'Large tree, left to right';
		  description: 'The sixty classes of the large tree with levels as columns: long names stack better than they spread.';
		  edges: self largeHierarchyEdges;
		  parameters: {
			  (#orientation -> #leftRight).
			  (#verticalGap -> 8) };
		  yourself
]

{ #category : 'orientation' }
LmTreeLayout >> breadthOf: anExtent [
	"Answer the size of anExtent along a level of the tree."

	^ self isVertical
		  ifTrue: [ anExtent x ]
		  ifFalse: [ anExtent y ]
]

{ #category : 'orientation' }
LmTreeLayout >> depthOf: anExtent [
	"Answer the size of anExtent from one level to the next."

	^ self isVertical
		  ifTrue: [ anExtent y ]
		  ifFalse: [ anExtent x ]
]

{ #category : 'accessing' }
LmTreeLayout >> horizontalGap [

	^ horizontalGap
]

{ #category : 'accessing' }
LmTreeLayout >> horizontalGap: aNumber [

	horizontalGap := aNumber
]

{ #category : 'initialization' }
LmTreeLayout >> initialize [

	super initialize.
	horizontalGap := 20.
	verticalGap := 40.
	orientation := #topDown
]

{ #category : 'orientation' }
LmTreeLayout >> isVertical [
	"Answer whether the levels of the tree are rows (the tree grows up or down)."

	^ #( #topDown #bottomUp ) includes: orientation
]

{ #category : 'accessing' }
LmTreeLayout >> orientation [

	^ orientation
]

{ #category : 'accessing' }
LmTreeLayout >> orientation: aSymbol [

	orientation := aSymbol
]

{ #category : 'placing' }
LmTreeLayout >> place: aLevel [

	^ self runClass new place: aLevel with: self
]

{ #category : 'orientation' }
LmTreeLayout >> positionAtBreadth: aBreadth depth: aDepth extent: anExtent [
	"Answer the top-left corner of a node whose start along its level is aBreadth and whose start from the roots is aDepth."

	orientation = #topDown ifTrue: [ ^ aBreadth @ aDepth ].
	orientation = #bottomUp ifTrue: [ ^ aBreadth @ (aDepth + anExtent y) negated ].
	orientation = #leftRight ifTrue: [ ^ aDepth @ aBreadth ].
	^ (aDepth + anExtent x) negated @ aBreadth
]

{ #category : 'private' }
LmTreeLayout >> runClass [
	"Answer the class of the object computing one placement."

	^ LmTreeLayoutRun
]

{ #category : 'accessing' }
LmTreeLayout >> verticalGap [

	^ verticalGap
]

{ #category : 'accessing' }
LmTreeLayout >> verticalGap: aNumber [

	verticalGap := aNumber
]
