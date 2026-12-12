"
I fill a rectangle of a given `extent` with the nodes of a container and all the nodes below them: each node gets an area proportional to its weight, and the children of a node share its box, inside its padding, cut by my `tiling` (squarified by default). Edges are ignored for placement, and hidden unless `showEdges` is set. See `LmLayout` for what all layouts share.

```
   +-------------------+---------+     each node gets an area
   | A (weight 6)      | B (3)   |     proportional to its
   |  +-----+-------+  |         |     weight; children share
   |  | a1  |  a2   |  +---------+     the box of their parent,
   |  +-----+-------+  | C (1)   |     inside its padding
   +-------------------+---------+
```

## Examples

```
LmTreeMapLayout exampleNestedPackages.
LmBlocGraphBuilder exampleTreeMap
```

## Design Rationale

- **I size the nodes.** Other layouts place nodes of a given extent; I decide the extents, top-down from mine. So I answer true to `sizesNodes`, and `LmLayoutEngine` gives me the whole subtree of my container (`boundsOfDescendantsOf:`) instead of laying it out bottom-up. The layouts of the descendants are not used.
- **The hierarchy is the nesting of the graph.** Roassal's `RSTreeMapLayout` keeps the tree aside, in properties of flat shapes; I use the compound nodes of Laymina, so a treemap is drawn as boxes in boxes and no other tree is needed.
- **The padding of a node is its inset**: its children fill its box inside its padding, which leaves room for its label.
- **Weights are given for leaves only**, by a block on their model (`weight:`, 1 by default); a node with children weighs the sum of their weights, so the areas always add up.
- **Edges are hidden by default** (`showsEdges`): the nesting already shows the hierarchy, and edges drawn across the boxes only clutter it. `LmLayoutEngine` neither routes the edges between my nodes nor puts them in the result.
- **Tilings follow d3** (`tiling:`): `#squarify` (Bruls, Huizing and van Wijk; the heaviest first, boxes close to squares), `#slice`, `#dice`, `#sliceDice` (dice at the top, then alternating with depth) and `#binary` (halves by weight, cutting the longer side), plus `#resquarify` (d3): squarify, but laid out from a previous result (`LmGraph>>computeLayoutFrom:`) each node keeps the rows its children were tiled in (`LmLayoutResult>>tilingOf:`), resized to the new weights; gone children leave their row, new ones are squarified in what is left. Boxes then stay in place when weights change, at the cost of less square boxes. All but the two squarify tilings keep the order of the children, so a reader can find a node by its place; squarify gives the most readable boxes.
- I cannot place a level for another layout (`LmComponentsLayout`): `place:` signals an error, and the layout editor of the studio does not offer me there.

## Usage

1. Users create me (`LmTreeMapLayout new`), set my extent and weight block, and give me to a container with `LmNodeContainer>>layout:`, usually the graph.
2. My parameters, described by `parameters`: `extent` (600 @ 400), the width and height the nodes fill; `tiling` (#squarify; #resquarify to stay close to a previous result); `showEdges` (false), whether the edges between my nodes are drawn. `weight:` is not a parameter: a block cannot be edited in a form.
3. `LmLayoutEngine>>layOut:` sends me `boundsOfDescendantsOf:`, which an `LmTreeMapRun` computes. The container then takes my extent and its padding around it.
4. `LmBlocGraphBuilder>>place:` gives the leaf elements the extents I computed.

## Invariants and Assumptions

- The leaves of a node tile its box inside its padding; a leaf of weight 0 (or less) gets an empty box.
- Nodes have no extent of their own here: the one given at their creation is ignored.
"
Class {
	#name : 'LmTreeMapLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'extent',
		'weight',
		'showEdges',
		'tiling'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmTreeMapLayout class >> description [

	^ 'Fills a rectangle with the nodes, each with an area proportional to its weight; the children of a node fill it, inside its padding (squarified treemap). Edges are ignored.'
]

{ #category : 'examples' }
LmTreeMapLayout class >> exampleNestedPackages [
	"Inspect packages holding classes laid out as a treemap: each package box shares its area among its classes."

	<example>
	| graph |
	graph := LmGraph instanceNestedPackages.
	graph layout: self instanceSmall.
	^ graph computeLayout inspect
]

{ #category : 'instances' }
LmTreeMapLayout class >> instanceSmall [
	"A treemap filling 300 @ 200, each leaf weighing 1."

	<sampleInstance>
	^ self new
		  extent: 300 @ 200;
		  yourself
]

{ #category : 'describing' }
LmTreeMapLayout class >> layoutName [

	^ 'Treemap'
]

{ #category : 'samples' }
LmTreeMapLayout class >> methodCounts [
	"Answer the weights of the classes of my samples: about their number of methods."

	^ Dictionary newFrom: {
		  (#Collection -> 180).
		  (#SequenceableCollection -> 230).
		  (#HashedCollection -> 40).
		  (#OrderedCollection -> 70).
		  (#ArrayedCollection -> 50).
		  (#Array -> 60).
		  (#String -> 330).
		  (#Set -> 30).
		  (#Dictionary -> 90).
		  (#Magnitude -> 15).
		  (#Number -> 200).
		  (#Integer -> 260).
		  (#Float -> 170).
		  (#Fraction -> 60).
		  (#ScaledDecimal -> 30).
		  (#Stream -> 90).
		  (#PositionableStream -> 70).
		  (#ReadStream -> 20).
		  (#WriteStream -> 60) }
]

{ #category : 'describing' }
LmTreeMapLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder point: #extent)
		label: 'Extent';
		default: 600 @ 400;
		help: 'Width and height of the rectangle the nodes fill.'.
	(aBuilder choice: #tiling)
		label: 'Tiling';
		choices: #( #squarify #resquarify #slice #dice #sliceDice #binary );
		default: #squarify;
		help:
			'How children share the box of their parent: squarify makes boxes close to squares; resquarify too, but laid out again it keeps the previous rows and only resizes them, so boxes stay in place; slice stacks them, dice puts them side by side, sliceDice alternates the two with depth, binary cuts halves by weight; all but the two squarify tilings keep the order of the children.'.
	(aBuilder boolean: #showEdges)
		label: 'Show edges';
		default: false;
		help: 'Draw the edges between the nodes of the treemap; the nesting already shows the hierarchy.'
]

{ #category : 'samples' }
LmTreeMapLayout class >> sampleSliceDice [

	<layoutSample>
	^ self sampleWeightedBoxes
		  name: 'Weighted packages, slice and dice';
		  description: 'The same packages tiled by alternating slices instead of squares: thinner tiles, but in the given order.';
		  parameters: {
			  (#extent -> (900 @ 600)).
			  (#tiling -> #sliceDice).
			  (#weight -> [ :model | self methodCounts at: model ifAbsent: [ 1 ] ]) };
		  yourself
]

{ #category : 'samples' }
LmTreeMapLayout class >> sampleWeightedBoxes [

	<layoutSample>
	^ self newSample
		  name: 'Weighted packages';
		  description: 'Three packages holding their classes, each class weighted by its number of methods.';
		  nodes: #( #Collections #Numbers #Streams );
		  boxes: {
			  (#Collections
			   ->
				   #( #Collection #SequenceableCollection #HashedCollection #OrderedCollection #ArrayedCollection #Array #String #Set #Dictionary )).
			  (#Numbers -> #( #Magnitude #Number #Integer #Float #Fraction #ScaledDecimal )).
			  (#Streams -> #( #Stream #PositionableStream #ReadStream #WriteStream )) };
		  parameters: {
			  (#extent -> (900 @ 600)).
			  (#weight -> [ :model | self methodCounts at: model ifAbsent: [ 1 ] ]) };
		  yourself
]

{ #category : 'describing' }
LmTreeMapLayout class >> usesEdges [

	^ false
]

{ #category : 'placing' }
LmTreeMapLayout >> boundsOfDescendantsOf: aContainer from: aPreviousResult into: aResult [
	"Answer the bounds of every node below aContainer, each relative to its parent. With #squarify and #resquarify, keep in aResult the rows each node was tiled in; with #resquarify, tile again in the rows of aPreviousResult where it has them."

	^ (LmTreeMapRun on: aContainer layout: self)
		  previous: aPreviousResult;
		  result: aResult;
		  bounds
]

{ #category : 'accessing' }
LmTreeMapLayout >> extent [
	"Answer the extent of the rectangle my nodes fill."

	^ extent
]

{ #category : 'accessing' }
LmTreeMapLayout >> extent: aPoint [

	extent := aPoint
]

{ #category : 'initialization' }
LmTreeMapLayout >> initialize [

	super initialize.
	extent := 600 @ 400.
	showEdges := false.
	weight := [ :model | 1 ]
]

{ #category : 'placing' }
LmTreeMapLayout >> laidOutExtent [
	"Answer my extent: I fill it whatever the nodes."

	^ extent
]

{ #category : 'placing' }
LmTreeMapLayout >> place: aLevel [
	"I decide the extents of the nodes, which a placement cannot do: LmLayoutEngine sends me boundsOfDescendantsOf: instead."

	^ self error: 'A treemap sizes its nodes: give it to a container (LmNodeContainer>>layout:), not to another layout.'
]

{ #category : 'accessing' }
LmTreeMapLayout >> showEdges [

	^ showEdges
]

{ #category : 'accessing' }
LmTreeMapLayout >> showEdges: aBoolean [

	showEdges := aBoolean
]

{ #category : 'testing' }
LmTreeMapLayout >> showsEdges [

	^ showEdges
]

{ #category : 'testing' }
LmTreeMapLayout >> sizesNodes [

	^ true
]

{ #category : 'accessing' }
LmTreeMapLayout >> tiling [

	^ tiling ifNil: [ #squarify ]
]

{ #category : 'accessing' }
LmTreeMapLayout >> tiling: aSymbol [
	"How the children share the box of their parent (d3's tilings): #squarify (boxes close to squares), #resquarify (as squarify, but laid out from a previous result it keeps the rows of the previous tiling and only changes their sizes, so that boxes do not jump when weights change), #slice (stacked from top to bottom, in order), #dice (side by side, in order), #sliceDice (dice at the top, then slice and dice in turn with depth) or #binary (halves by weight, in order, cutting the longer side)."

	tiling := aSymbol
]

{ #category : 'accessing' }
LmTreeMapLayout >> weight [

	^ weight
]

{ #category : 'accessing' }
LmTreeMapLayout >> weight: aBlock [
	"aBlock answers the weight of the model of a leaf; a node with children weighs the sum of their weights. Each leaf weighs 1 by default."

	weight := aBlock
]

{ #category : 'weighing' }
LmTreeMapLayout >> weightOfLeaf: aNode [
	"Answer the weight of aNode, a leaf; a negative weight counts as 0."

	^ (weight value: aNode model) max: 0
]
