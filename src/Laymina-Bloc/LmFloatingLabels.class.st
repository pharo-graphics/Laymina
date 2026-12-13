"
I describe the floating labels of a graph drawing: the label of a node shown in a small bubble beside it, outside its shape, so that it can be read even when the node is too small to hold it (the small circles of a circle packing, tiny boxes). I know which sides of a node to try, the gap to keep from it and the text to show, and I place a bubble: `boundsFor:beside:avoiding:within:` answers where it goes, `newElementFor:` the Bloc element showing it.

## Examples

```
LmFloatingLabels exampleCirclePack
```

## Design Rationale

- The placement is kept apart from Bloc: it works on rectangles only, so it can be checked without opening a window, and `LmBlocGraphBuilder` keeps no more than one slot for all the settings of the bubbles.
- A bubble goes on the first side (`#top`, `#right`, `#bottom`, `#left` by default) where it covers no other leaf and stays in the limit given; when no side is free, on the first side anyway: a label hiding a neighbor is better than no label.
- The bubble lets the mouse go through (`preventMouseEvents`): otherwise, appearing over the edge of the node, it would take the hover away and make the node leave and enter again, blinking.

## Usage

1. A client creates me and hands me to `LmBlocGraphBuilder>>floatingLabels:` before building; `LmLayoutStudioPresenter>>floatingLabels` does it when its ""Floating labels"" check box is on.
2. The builder makes the element of each leaf float its label on hover (`LmBlocGraphBuilder>>floatLabelOnHover:`); entering a leaf, `LmBlocGraphBuilder>>showFloatingLabelOf:` asks me for the bubble and its place, avoiding the other leaves, and adds it on top of the graph; leaving it removes the bubble.

I am mutable while configured and stateless once in use: one instance can serve several builders.

## Implementation Notes

- Only hover is supported so far: bubbles for selected nodes, always shown for nodes whose own label is hidden, kept inside the visible area of `LmZoomPanElement` and at a constant size while zooming are still to come.
"
Class {
	#name : 'LmFloatingLabels',
	#superclass : 'Object',
	#instVars : [
		'sides',
		'gap',
		'text'
	],
	#category : 'Laymina-Bloc',
	#package : 'Laymina-Bloc'
}

{ #category : 'examples' }
LmFloatingLabels class >> exampleCirclePack [
	"Open the circle packing of the Collection hierarchy: hovering a class, even a circle too small for its name, floats its name beside it."

	<example>
	^ LmBlocGraphBuilder
		  open: (LmBlocGraphBuilder instanceCirclePack
			   floatingLabels: self instanceLeftFirst;
			   yourself)
		  titled: 'Laymina: floating labels'
]

{ #category : 'instances' }
LmFloatingLabels class >> instanceLeftFirst [
	"Floating labels tried first on the left of a node, then on its right, a gap of 6 pixels away."

	<sampleInstance>
	^ self new
		  sides: #( #left #right #top #bottom );
		  gap: 6;
		  yourself
]

{ #category : 'placing' }
LmFloatingLabels >> boundsFor: anExtent beside: aRectangle avoiding: aCollection within: aLimit [
	"Answer where a label of anExtent goes beside a node drawn in aRectangle: on the first of my sides where it covers none of the rectangles of aCollection and stays in aLimit (no limit when nil); on my first side when no side is free."

	| candidates |
	candidates := sides collect: [ :each | self boundsFor: anExtent on: each of: aRectangle ].
	^ candidates
		  detect: [ :each |
			  (aLimit isNil or: [ aLimit containsRect: each ]) and: [ aCollection noneSatisfy: [ :obstacle | obstacle intersects: each ] ] ]
		  ifNone: [ candidates first ]
]

{ #category : 'private' }
LmFloatingLabels >> boundsFor: anExtent on: aSide of: aRectangle [
	"Answer the bounds of a label of anExtent centered on aSide of aRectangle, at my gap from it."

	| center |
	center := aRectangle floatCenter.
	aSide = #top ifTrue: [ ^ center x - (anExtent x / 2) @ (aRectangle top - gap - anExtent y) extent: anExtent ].
	aSide = #bottom ifTrue: [ ^ center x - (anExtent x / 2) @ (aRectangle bottom + gap) extent: anExtent ].
	aSide = #right ifTrue: [ ^ aRectangle right + gap @ (center y - (anExtent y / 2)) extent: anExtent ].
	^ aRectangle left - gap - anExtent x @ (center y - (anExtent y / 2)) extent: anExtent
]

{ #category : 'accessing' }
LmFloatingLabels >> gap: aNumber [
	"Keep aNumber pixels between a node and its label."

	gap := aNumber
]

{ #category : 'initialization' }
LmFloatingLabels >> initialize [

	super initialize.
	sides := #( #top #right #bottom #left ).
	gap := 4.
	text := [ :model | model printString ]
]

{ #category : 'building' }
LmFloatingLabels >> newElementFor: aModel [
	"Answer the bubble showing the label of the node of aModel: the text on a white rounded background with a thin border. It lets the mouse go through, so that it never takes the hover away from the node below it."

	^ BlElement new
		  id: #lmFloatingLabel;
		  layout: BlFrameLayout new;
		  constraintsDo: [ :c |
			  c horizontal fitContent.
			  c vertical fitContent ];
		  padding: (BlInsets
			   top: 2
			   left: 4
			   bottom: 2
			   right: 4);
		  background: Color white;
		  border: (BlBorder paint: Color gray width: 1);
		  geometry: (BlRoundedRectangleGeometry cornerRadius: 3);
		  preventMouseEvents;
		  addChild: (BlTextElement new text: (self textOf: aModel) asRopedText);
		  yourself
]

{ #category : 'accessing' }
LmFloatingLabels >> sides: anArray [
	"Try the sides of a node in the order of anArray, made of #top, #right, #bottom and #left."

	sides := anArray
]

{ #category : 'accessing' }
LmFloatingLabels >> text: aBlock [
	"Show the string aBlock answers for the model of a node."

	text := aBlock
]

{ #category : 'accessing' }
LmFloatingLabels >> textOf: aModel [
	"Answer the string shown in the label of the node of aModel."

	^ text value: aModel
]
