"
I gather the examples of Roassal's sunburst (`RSSunburstExamples`) redone with Laymina: `LmSunburstLayout` drawn by `LmBlocGraphBuilder`, to see how close the two get. Each `example…` method says which Roassal example it follows and what differs.

## Examples

```
LmSunburstExamples example01Basic.
LmSunburstExamples example02MultipleRoots.
LmSunburstExamples example03ConstantWidth.
LmSunburstExamples example04Edges.
LmSunburstExamples example07Fade
```

## Design Rationale

- **No Roassal dependency.** Colors come from a copy of d3's category20c palette (`category20c`), as `NSScale category20c` gives them in Roassal; roots taken from Roassal classes are replaced by Bloc classes.
- **Angles turn the other way.** Roassal draws angles counterclockwise, Bloc clockwise: the drawings are mirror images of Roassal's.

## Usage

1. Users run the `example…` methods; each opens a space.
2. `instance…` methods answer the builders, which tests use.
"
Class {
	#name : 'LmSunburstExamples',
	#superclass : 'Object',
	#category : 'Laymina-Bloc-Examples',
	#package : 'Laymina-Bloc',
	#tag : 'Examples'
}

{ #category : 'private' }
LmSunburstExamples class >> addSuperclassEdgesBelow: aNode in: aGraph [

	aNode children do: [ :each |
		aGraph addEdgeFromModel: each model toModel: aNode model.
		self addSuperclassEdgesBelow: each in: aGraph ]
]

{ #category : 'colors' }
LmSunburstExamples class >> category20c [
	"Answer d3's category20c palette, as Roassal's NSScale category20c."

	^ #( '3182bd' '6baed6' '9ecae1' 'c6dbef' 'e6550d' 'fd8d3c' 'fdae6b' 'fdd0a2' '31a354' '74c476' 'a1d99b' 'c7e9c0' '756bb1'
	     '9e9ac8' 'bcbddc' 'dadaeb' '636363' '969696' 'bdbdbd' 'd9d9d9' ) collect: [ :each | Color fromHexString: each ]
]

{ #category : 'colors' }
LmSunburstExamples class >> colorScale [
	"Answer a block giving each new model the next color of category20c, the same color to the same model, as an ordinal scale does."

	| palette colors |
	palette := self category20c.
	colors := IdentityDictionary new.
	^ [ :model | colors at: model ifAbsentPut: [ palette at: colors size \\ palette size + 1 ] ]
]

{ #category : 'examples' }
LmSunburstExamples class >> example01Basic [
	"Roassal's example01Basic: the Collection hierarchy as a sunburst, Collection in the center."

	<example>
	^ self open: self instanceBasic titled: 'basic'
]

{ #category : 'examples' }
LmSunburstExamples class >> example02MultipleRoots [
	"Roassal's example02MultipleRoots: several hierarchies make the first ring, around an empty center."

	<example>
	^ self open: self instanceMultipleRoots titled: 'multiple roots'
]

{ #category : 'examples' }
LmSunburstExamples class >> example03ConstantWidth [
	"Roassal's example03ConstantStrategy: rings of a constant width; the disk grows with the depth."

	<example>
	^ self open: self instanceConstantWidth titled: 'constant width'
]

{ #category : 'examples' }
LmSunburstExamples class >> example04Edges [
	"Roassal's example04Edges: arrows from each class to its superclass, attached to the centroids of the slices."

	<example>
	^ self open: self instanceEdges titled: 'edges'
]

{ #category : 'examples' }
LmSunburstExamples class >> example07Fade [
	"Roassal's example07FadeInteraction: hover a slice to fade the others but its path from the center, written at the top."

	<example>
	| space |
	space := BlSpace new.
	space title: 'Laymina sunburst: fade'.
	space extent: 600 @ 600.
	space root addChild: self instanceFade.
	^ space show
]

{ #category : 'private' }
LmSunburstExamples class >> fade: aBuilder along: aNode label: aTextElement [
	"Fade all slices of aBuilder but those of the path of aNode, and show that path in aTextElement. Bloc multiplies the opacity of an element by that of its parents, so only the slices leaving the path are made transparent; those below them inherit it."

	| path |
	path := self pathOf: aNode.
	aBuilder graph allChildrenDo: [ :each |
		(aBuilder nodeElementFor: each) opacity:
			(((path includes: each) not and: [ each parent isGraph or: [ path includes: each parent ] ])
				 ifTrue: [ 0.3 ]
				 ifFalse: [ 1 ]) ].
	aTextElement text: ('>>' join: (path collect: [ :each | each model printString ])) asRopedText
]

{ #category : 'instances' }
LmSunburstExamples class >> instanceBasic [
	"Roassal's example01Basic: the Collection hierarchy, each leaf weighing 1, in a disk of 500 @ 500."

	<sampleInstance>
	| builder |
	builder := LmBlocGraphBuilder new.
	builder layout: self roassalLayout.
	builder nodes: { Collection } children: [ :each | self subclassesOf: each ].
	^ self slicesOf: builder bordered: false
]

{ #category : 'instances' }
LmSunburstExamples class >> instanceConstantWidth [
	"Roassal's example03ConstantStrategy: rings 25 wide around a center of 50."

	<sampleInstance>
	| builder |
	builder := LmBlocGraphBuilder new.
	builder layout: (self roassalLayout
		 ringWidth: 25;
		 yourself).
	builder nodes: { Collection } children: [ :each | self subclassesOf: each ].
	^ self slicesOf: builder bordered: false
]

{ #category : 'instances' }
LmSunburstExamples class >> instanceEdges [
	"Roassal's example04Edges: the basic sunburst with an arrow from each class to its superclass, between the centroids of their slices."

	<sampleInstance>
	| builder |
	builder := self instanceBasic.
	builder graph layout showEdges: true.
	builder graph children do: [ :each | self addSuperclassEdgesBelow: each in: builder graph ].
	^ builder
]

{ #category : 'instances' }
LmSunburstExamples class >> instanceFade [
	"Roassal's example07FadeInteraction: the basic sunburst, bordered, where hovering a slice fades all slices but those of its path from the center, and a label at the top left shows that path (Collection>>Set>>...)."

	<sampleInstance>
	| builder graphElement label root |
	builder := self slicesOf: self instanceBasic bordered: true.
	builder highlightsOnHover: false.
	graphElement := builder build.
	label := BlTextElement new.
	label position: 0 @ 0.
	root := BlElement new
		        layout: BlBasicLayout new;
		        extent: builder result extent + (0 @ 20);
		        addChild: graphElement;
		        addChild: label;
		        yourself.
	graphElement position: 0 @ 20.
	builder graph allChildrenDo: [ :node |
		(builder nodeElementFor: node)
			addEventHandlerOn: BlMouseEnterEvent do: [ :event | self fade: builder along: node label: label ];
			addEventHandlerOn: BlMouseLeaveEvent do: [ :event | self unfade: builder label: label ] ].
	^ root
]

{ #category : 'instances' }
LmSunburstExamples class >> instanceMultipleRoots [
	"Roassal's example02MultipleRoots, with Bloc classes for the Roassal ones: three hierarchies around an empty center, bordered slices."

	<sampleInstance>
	| builder |
	builder := LmBlocGraphBuilder new.
	builder layout: (self roassalLayout
		 hasCenter: false;
		 yourself).
	builder
		nodes: {
			String.
			BlEvent.
			BlLayout }
		children: [ :each | self subclassesOf: each ].
	^ self slicesOf: builder bordered: true
]

{ #category : 'private' }
LmSunburstExamples class >> open: aBuilder titled: aString [

	^ LmBlocGraphBuilder open: aBuilder titled: 'Laymina sunburst: ' , aString
]

{ #category : 'private' }
LmSunburstExamples class >> pathOf: aNode [
	"Answer aNode and the nodes holding it, from the outermost."

	| path node |
	path := OrderedCollection new.
	node := aNode.
	[ node isGraph ] whileFalse: [
		path addFirst: node.
		node := node parent ].
	^ path
]

{ #category : 'private' }
LmSunburstExamples class >> roassalLayout [
	"Answer a sunburst turning counterclockwise, as Roassal's do."

	^ LmSunburstLayout new
		  clockwise: false;
		  yourself
]

{ #category : 'private' }
LmSunburstExamples class >> slicesOf: aBuilder bordered: aBoolean [
	"Draw the nodes of aBuilder as plain slices, filled by category20c, with a thin white border when aBoolean (Roassal's withBorder), without labels."

	| color shape |
	color := self colorScale.
	shape := [ :model |
		         | element |
		         element := BlElement new background: (color value: model).
		         aBoolean ifTrue: [ element border: (BlBorder paint: Color white width: 1) ].
		         element ].
	aBuilder
		nodeShape: shape;
		compoundShape: shape.
	^ aBuilder
]

{ #category : 'private' }
LmSunburstExamples class >> subclassesOf: aClass [
	"Answer the subclasses of aClass in the order Roassal explores them."

	^ aClass subclasses
]

{ #category : 'private' }
LmSunburstExamples class >> unfade: aBuilder label: aTextElement [

	aBuilder graph allChildrenDo: [ :each | (aBuilder nodeElementFor: each) opacity: 1 ].
	aTextElement text: '' asRopedText
]
