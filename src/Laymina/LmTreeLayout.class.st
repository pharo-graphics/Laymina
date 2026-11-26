"
I draw the edges of a level as a tidy tree (Reingold-Tilford): each parent is centered above its children, and neighbor subtrees are packed as close as their contours allow, with `horizontalGap` between them. Levels of the tree are `verticalGap` apart and as thick as their thickest node. `orientation` chooses where the roots are: `#topDown`, `#bottomUp`, `#leftRight` or `#rightLeft`. See `LmLayout` for what all layouts share.

## Examples

```
LmTreeLayout exampleCollectionHierarchy
```

## Design Rationale

- Nodes of different sizes are handled by contours (for each depth, the extent a subtree covers) instead of a fixed node width.
- Graphs that are not trees are accepted: I take a spanning forest. Roots are the nodes without predecessor, in level order, then the first unreached node of each remaining cycle; each node is the child of the first node reaching it in a depth-first walk. Other edges do not move nodes but are still routed.
- Several roots give a forest packed side by side like siblings; there is no separate component packing.
- The algorithm is written for a top-down tree; orientations only map the breadth and depth of the tree to x and y.

## Usage

Created by users (`LmTreeLayout new orientation: #leftRight`); `place:` creates an `LmTreeLayoutRun` per level.
"
Class {
	#name : 'LmTreeLayout',
	#superclass : 'LmLayout',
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

	^ 'Draws the edges as a tidy tree (Reingold-Tilford): each parent is centered above its children and subtrees are packed as close as their contours allow. Several roots give a forest.'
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
LmTreeLayout class >> parameters [

	^ super parameters , {
		  ((LmParameter number: #horizontalGap)
			   label: 'Sibling gap';
			   default: 20;
			   minimum: 0;
			   help: 'Space between two neighbor subtrees.';
			   yourself).
		  ((LmParameter number: #verticalGap)
			   label: 'Level gap';
			   default: 40;
			   minimum: 0;
			   help: 'Space between a parent and its children.';
			   yourself).
		  ((LmParameter choice: #orientation)
			   label: 'Orientation';
			   choices: #( #topDown #bottomUp #leftRight #rightLeft );
			   default: #topDown;
			   help: 'Where the roots are, and toward which side the tree grows.';
			   yourself) }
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

	^ LmTreeLayoutRun new place: aLevel with: self
]

{ #category : 'orientation' }
LmTreeLayout >> positionAtBreadth: aBreadth depth: aDepth extent: anExtent [
	"Answer the top-left corner of a node whose start along its level is aBreadth and whose start from the roots is aDepth."

	orientation = #topDown ifTrue: [ ^ aBreadth @ aDepth ].
	orientation = #bottomUp ifTrue: [ ^ aBreadth @ (aDepth + anExtent y) negated ].
	orientation = #leftRight ifTrue: [ ^ aDepth @ aBreadth ].
	^ (aDepth + anExtent x) negated @ aBreadth
]

{ #category : 'accessing' }
LmTreeLayout >> verticalGap [

	^ verticalGap
]

{ #category : 'accessing' }
LmTreeLayout >> verticalGap: aNumber [

	verticalGap := aNumber
]
