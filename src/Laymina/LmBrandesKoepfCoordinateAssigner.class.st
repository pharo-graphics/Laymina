"
I am the default coordinate assignment phase of `LmSugiyamaLayout`, after Brandes and Koepf: once every layer has its order, I choose the x of each vertex, nodes and the dummy vertices long edges go through. The order and the smallest gaps are fixed; what is left is where each vertex sits. Good positions give short and straight edges, long edges running vertically, and parents centered above their children.

A simpler assigner (`LmSimpleCoordinateAssigner`) pulls each vertex toward the mean of its neighbors. A dummy then competes for room with real nodes on wide layers, and long edges get pushed aside and zigzag:

```
mean of neighbors               Brandes and Koepf
  A          B                    A          B
  |\         |                    |          |
  | \        |                    |          |
  |  .-------+---.   (bend)       .          |    (bends stacked in one column)
  | /        |                    |          |
  C          D                    C          D
```

I work in four steps:

1. **Protect long edges.** A segment between two dummies is an inner segment of a long edge. When it crosses an ordinary segment, the ordinary one gives way (it is marked, type 1 conflicts).
2. **Vertical alignment.** Layer by layer, each vertex is aligned with its median neighbor above, unless the segment is marked or crosses an alignment already made. Aligned vertices form vertical blocks: a whole long edge becomes one block, a straight line with at most two bends, at its ends.
3. **Horizontal compaction.** Blocks are put as far left as the gaps allow.
4. **Balance.** Steps 2 and 3 are done four ways: aligning with neighbors above or below, packing left or right. Each placement leans toward its corner; the four are aligned on the narrowest, and each vertex gets the mean of its two middle x, which centers parents and keeps the drawing symmetric.

## Examples

```
LmBrandesKoepfCoordinateAssigner exampleLongEdge.
LmSugiyamaLayout exampleCoordinateAssigners
```

## Design Rationale

- **The default, for straight long edges.** With the other phases unchanged and measured with `LmLayoutMetrics` on fourteen graphs of the image, every long edge is vertical (124 of 124 in the large sample of `LmSugiyamaLayout`, 5 with `LmSimpleCoordinateAssigner`), and bends drop by 30 to 57 percent (large sample 699 to 298, Laymina 244 to 110, Kernel 126 to 76). Crossings stay about the same, as the order does not change. The price: total edge length grows by 15 to 35 percent on most graphs, since a column can sit far from the ends of its edge and the last segments become long diagonals, and the area often grows (large sample by 30 percent, a few graphs shrink). I take 10 to 20 percent longer. Choose `LmSimpleCoordinateAssigner` (`LmSugiyamaLayout class>>instanceSimpleCoordinates`) for compact drawings.
- **Nodes of any width.** The paper puts a unit between all vertices; two neighbors are here half of each width plus the node gap apart, as in dagre.
- **Compaction on a graph of blocks.** The compaction of the paper, with classes and shifts, has a flaw corrected in an erratum (Brandes, Walter and Zink, 2020). I compact as dagre does instead: a graph with an edge from a block to the block right of it in some layer, weighted by their separation; each block goes as far left as its left neighbors allow, then as far right as its right neighbors allow. It is simple, correct, and linear in the number of vertices and segments.
- dot does not use me: it places vertices with network simplex on an auxiliary graph, an optimal but heavier method. I am what dagre uses and an option of ELK and OGDF.
- **Deterministic**: medians, ties and block order follow the order of the layers.

## Usage

`LmSugiyamaLayout` holds me (`initialize`) and sends `centersOf:nodeGap:layerGap:` (see `LmCoordinateAssigner`). I create one `LmBrandesKoepfRun` per direction and combine their results. I am stateless.

## Implementation Notes

- The four directions are one computation (aligning with neighbors above, packing left) on transformed layers: reversed in order to align with neighbors below, each layer reversed to pack right, x then negated. See `LmBrandesKoepfRun`.
- Balancing takes, for each vertex, the two middle values of four placements; each placement keeps the gaps, and so does the result on the graphs tried (tested on the large sample).
- The leftmost border is put at 0.

References: U. Brandes, B. Koepf, Fast and simple horizontal coordinate assignment, Graph Drawing 2001; U. Brandes, J. Walter, J. Zink, Erratum: Fast and simple horizontal coordinate assignment, 2020.
"
Class {
	#name : 'LmBrandesKoepfCoordinateAssigner',
	#superclass : 'LmCoordinateAssigner',
	#instVars : [
		'alignment'
	],
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmBrandesKoepfCoordinateAssigner class >> exampleLongEdge [
	"Inspect the centers of the vertices of a layering with a long edge, its dummy vertex included."

	<example>
	^ (self instanceDefault centersOf: LmLayering instanceWithLongEdge nodeGap: 20 layerGap: 40) inspect
]

{ #category : 'instances' }
LmBrandesKoepfCoordinateAssigner class >> instanceDefault [

	<sampleInstance>
	^ self new
]

{ #category : 'private' }
LmBrandesKoepfCoordinateAssigner >> alignToNarrowest: aCollectionOfPlacements of: aLayering [
	"Each placement is leftToRight -> xs. Shift the placements packed to the left so that their left border is that of the narrowest placement, and those packed to the right so that their right border is its right border."

	| narrowest left right |
	narrowest := aCollectionOfPlacements detectMin: [ :each |
		             (self rightOf: each value in: aLayering) - (self leftOf: each value in: aLayering) ].
	left := self leftOf: narrowest value in: aLayering.
	right := self rightOf: narrowest value in: aLayering.
	aCollectionOfPlacements do: [ :each |
		| shift |
		shift := each key
			         ifTrue: [ left - (self leftOf: each value in: aLayering) ]
			         ifFalse: [ right - (self rightOf: each value in: aLayering) ].
		each value keysAndValuesDo: [ :vertex :x | each value at: vertex put: x + shift ] ]
]

{ #category : 'accessing' }
LmBrandesKoepfCoordinateAssigner >> alignment [

	^ alignment ifNil: [ #balanced ]
]

{ #category : 'accessing' }
LmBrandesKoepfCoordinateAssigner >> alignment: aSymbol [
	"Use one run of Brandes and Koepf (#upLeft, #upRight, #downLeft, #downRight: dagre's align UL, UR, DL, DR) instead of balancing the four (#balanced)."

	alignment := aSymbol
]

{ #category : 'private' }
LmBrandesKoepfCoordinateAssigner >> balance: aCollectionOfXs [
	"Give each vertex the mean of its two middle x among the four placements."

	| result |
	result := IdentityDictionary new.
	aCollectionOfXs first keysDo: [ :vertex |
		| sorted |
		sorted := (aCollectionOfXs collect: [ :each | each at: vertex ] as: Array) sort.
		result at: vertex put: (sorted at: 2) + (sorted at: 3) / 2.0 ].
	^ result
]

{ #category : 'assigning' }
LmBrandesKoepfCoordinateAssigner >> centersOf: aLayering nodeGap: aGap layerGap: aLayerGap [
	"Place the vertices in the four directions of Brandes and Koepf, align the four placements on the narrowest one, and give each vertex the mean of its two middle x; with one alignment chosen, keep only its run. The leftmost border is at 0."

	| placements xs |
	self alignment = #balanced ifFalse: [
		xs := (LmBrandesKoepfRun
			       on: aLayering
			       gap: aGap
			       downward: (#( #upLeft #upRight ) includes: self alignment)
			       leftToRight: (#( #upLeft #downLeft ) includes: self alignment)) xs.
		self shift: xs toStartAtZeroIn: aLayering.
		^ self centersFrom: xs of: aLayering layerGap: aLayerGap ].
	placements := #( true false ) flatCollect: [ :downward |
		              #( true false ) collect: [ :leftToRight |
			              leftToRight -> (LmBrandesKoepfRun
				               on: aLayering
				               gap: aGap
				               downward: downward
				               leftToRight: leftToRight) xs ] ].
	self alignToNarrowest: placements of: aLayering.
	xs := self balance: (placements collect: [ :each | each value ]).
	self shift: xs toStartAtZeroIn: aLayering.
	^ self centersFrom: xs of: aLayering layerGap: aLayerGap
]

{ #category : 'private' }
LmBrandesKoepfCoordinateAssigner >> leftOf: aDictionary in: aLayering [
	"Answer the leftmost border of the vertices placed at the x of aDictionary."

	^ aDictionary keys
		  inject: Float infinity
		  into: [ :min :each | min min: (aDictionary at: each) - ((aLayering extentOf: each) x / 2.0) ]
]

{ #category : 'private' }
LmBrandesKoepfCoordinateAssigner >> rightOf: aDictionary in: aLayering [

	^ aDictionary keys
		  inject: Float infinity negated
		  into: [ :max :each | max max: (aDictionary at: each) + ((aLayering extentOf: each) x / 2.0) ]
]

{ #category : 'private' }
LmBrandesKoepfCoordinateAssigner >> shift: aDictionary toStartAtZeroIn: aLayering [

	| left |
	left := self leftOf: aDictionary in: aLayering.
	aDictionary keysAndValuesDo: [ :vertex :x | aDictionary at: vertex put: x - left ]
]
