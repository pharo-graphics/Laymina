"
I am a layering phase of `LmSugiyamaLayout` that keeps each layer within a maximum width, for wide and flat graphs: I answer the layer of each node, as the other layerers do (`layersOf:connections:`). `LmSugiyamaLayout` uses me when its `maximumLayerWidth` is positive.

```
   no limit (one wide layer)      maximumLayerWidth: 3
   layer 1  r                      layer 1  r
   layer 2  a b c d e f            layer 2  a b c
                                   layer 3  d e f
   layers kept within the width (the drawing may still spread)
```

## Examples

```
LmWidthBoundedLayerer instanceNarrow
```

## Design Rationale

- **List scheduling, as Coffman-Graham.** Layers are filled from the top; a node may go in a layer once all its predecessors are above it by their minimum length; the nodes with the longest path below them go first (`priorityOrderOf:predecessors:successors:`), so that the layering stays short.
- **Edges passing through take room.** The width of a layer counts its nodes, the gaps between them, and one gap for each edge passing through it, which gets a bend point there (`widthOf:nodes:passing:`); a node ends the edges coming to it. Counting nodes only would let the bends overflow the layer.
- **A layer always gets one ready node**, even too wide, so that every node gets a layer.
- **Known limit.** A node with many children cannot fit in a narrow width: all its edges pass through the layers below it, wherever its children go. Once a layer is too wide, I put one node in it, which builds a staircase on such graphs. Coordinate assignment spreads the drawing wider than I count; `LmLayerFitting` brings it back into the width afterwards. Bundling edges (concentrate, E18 of the backlog) and a layout advisor are planned to make a width goal reachable.

## Usage

1. `LmSugiyamaLayout>>effectiveLayerer` creates me with `maximumWidth:nodeGap:`, from its `maximumLayerWidth` and `nodeGap`.
2. I keep no state between two calls of `layersOf:connections:`.

## Implementation Notes

`LmWidthBoundedLayeringRun` does the work, keeping the available nodes and the passing edges up to date as nodes get a layer: the cost is about the number of layers times the nodes waiting, no longer quadratic in the nodes.

## Invariants and Assumptions

- The connections given are acyclic (cycles broken first), as for every layerer.
- Every layer holding two nodes or more is at most `maximumWidth` wide, edges passing through included.
"
Class {
	#name : 'LmWidthBoundedLayerer',
	#superclass : 'LmLongestPathLayerer',
	#instVars : [
		'maximumWidth',
		'nodeGap'
	],
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'instances' }
LmWidthBoundedLayerer class >> instanceNarrow [
	"A layerer keeping layers within 300, nodes 20 apart."

	<sampleInstance>
	^ self maximumWidth: 300 nodeGap: 20
]

{ #category : 'instance creation' }
LmWidthBoundedLayerer class >> maximumWidth: aWidth nodeGap: aGap [
	"Answer a layerer keeping each layer at most aWidth wide, nodes and edges passing through being aGap apart."

	^ self new setMaximumWidth: aWidth nodeGap: aGap
]

{ #category : 'layering' }
LmWidthBoundedLayerer >> layersOf: aLevel connections: aCollection [
	"Answer an IdentityDictionary mapping each node of aLevel to its layer (1 for the first): layers are filled from the top, each with the nodes whose predecessors are all above by their minimum length, those with the longest path below them first, as long as the layer stays within the maximum width (see widthOf:nodes:passing:). LmWidthBoundedLayeringRun keeps the nodes ready and the edges passing through up to date as nodes get a layer."

	| predecessors successors |
	predecessors := self adjacencyOf: aLevel from: aCollection using: [ :each | each value -> each key ].
	successors := self adjacencyOf: aLevel from: aCollection using: [ :each | each ].
	^ (LmWidthBoundedLayeringRun
		   layerer: self
		   level: aLevel
		   predecessors: predecessors
		   successors: successors
		   order: (self priorityOrderOf: aLevel predecessors: predecessors successors: successors)) layers
]

{ #category : 'accessing' }
LmWidthBoundedLayerer >> maximumWidth [
	"Answer the width a layer may not exceed, unless a single node is wider or the edges passing through it already take more room."

	^ maximumWidth
]

{ #category : 'accessing' }
LmWidthBoundedLayerer >> nodeGap [
	"Answer the space between two nodes of a layer, or between a node and an edge passing through it."

	^ nodeGap
]

{ #category : 'private' }
LmWidthBoundedLayerer >> priorityOrderOf: aLevel predecessors: aPredecessorDictionary successors: aSuccessorDictionary [
	"Answer the nodes of aLevel, those with the longest path below them first, then in level order: putting them early keeps the layering short."

	| below |
	below := IdentityDictionary new.
	(self topologicalOrderOf: aLevel predecessors: aPredecessorDictionary successors: aSuccessorDictionary) reverseDo: [ :node |
		below at: node put: ((aSuccessorDictionary at: node)
				 inject: 0
				 into: [ :max :each | max max: (below at: each) + (aLevel minimumLengthBetween: node and: each) ]) ].
	^ aLevel nodes asArray sort: [ :a :b | (below at: a) >= (below at: b) ]
]

{ #category : 'initialization' }
LmWidthBoundedLayerer >> setMaximumWidth: aWidth nodeGap: aGap [

	maximumWidth := aWidth.
	nodeGap := aGap
]

{ #category : 'private' }
LmWidthBoundedLayerer >> widthOf: aWidth nodes: aCount passing: anotherCount [
	"Answer the width of a layer holding aCount nodes, aWidth wide in all, and anotherCount edges passing through it: an edge passing through takes no room but its own gap, as its bend point does once coordinates are assigned."

	^ aWidth + (((aCount + anotherCount) - 1 max: 0) * nodeGap)
]
