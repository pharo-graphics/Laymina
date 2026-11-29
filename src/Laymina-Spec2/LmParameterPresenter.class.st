"
I edit one parameter of a layout, described by an `LmParameter`: a label with its help, next to an input that shows the current value and sets the new one in the layout. My subclasses each edit one kind of parameter. `LmParameterFormBuilder` picks the right one from the message a layout class sends it in `parametersOn:`, so a tool builds a form for any layout without knowing its parameters.

## Examples

```
LmParameterPresenter exampleAllKinds
```

## Design Rationale

- **The parameter does the work.** I read and write through `LmParameter>>valueIn:` and `value:in:`, so I edit any object with a getter and a setter of that name: a layout, but also the `extent` of an `LmNode` or the `layout` of an `LmGraph`.
- **Invalid values are ignored, not corrected.** A value the parameter does not accept (`LmParameter>>accepts:`, e.g. a number below its minimum) stays in my input but does not reach the layout.
- **One subclass per kind** keeps each input simple; a new kind comes with a new builder message and its own editor.
- **Label and input are separable.** My own layout puts them side by side, but `input`, `parameter`, `labelText` and `helpText` are public so that an owner can put them elsewhere: `LmLayoutStudioPresenter` shows the label in one column of a table and the input in another.
- **Nesting is polymorphic.** Every editor answers `nestedEditors`: none for me, the editors of the parameters of the held layout for `LmLayoutParameterPresenter`. A table walks them without asking for the kind of an editor.
- **No nil action.** Until a watcher is given with `whenValueChangedDo:`, my change action is a block doing nothing.

## Usage

Who creates editors and who uses them:

1. `LmParameterFormBuilder>>editorsOn:instantiatedBy:` creates one editor per parameter described to it and sends `setParameter:layout:`. `LmLayoutStudioPresenter>>showEditors` asks it for the editors of the edited layout and watches each with `whenValueChangedDo:` to draw its preview again; `LmLayoutParameterPresenter>>showNestedEditors` asks it for the editors of a nested layout.
2. A user changes the input; my subclass sends `valueChanged:`, which sets the value in the layout when the parameter accepts it and it differs from the current one, lets my subclass update itself (`updateAfterValueChange`), then evaluates the change action. `enter:` does the same from code.
3. An editor is bound to one parameter of one layout; its owner drops it when another layout is chosen.

## Invariants and Assumptions

- The change action is evaluated only when the layout really changed.
- The edited object answers the getter and setter named by the parameter selector.
"
Class {
	#name : 'LmParameterPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'parameter',
		'label',
		'changeAction',
		'editedLayout',
		'input'
	],
	#category : 'Laymina-Spec2-Parameters',
	#package : 'Laymina-Spec2',
	#tag : 'Parameters'
}

{ #category : 'examples' }
LmParameterPresenter class >> exampleAllKinds [
	"Open one editor of each kind of parameter, one below the other."

	<example>
	| presenter box |
	presenter := SpPresenter new.
	box := SpBoxLayout newTopToBottom spacing: 4.
	{
		LmNumberParameterPresenter instanceGridGap.
		LmBooleanParameterPresenter instanceGridSquare.
		LmChoiceParameterPresenter instanceTreeOrientation.
		LmPointParameterPresenter instanceNodeExtent.
		LmLayoutParameterPresenter instanceGraphLayout } do: [ :each | box add: each expand: false ].
	presenter layout: box.
	^ presenter asWindow
		  title: 'Laymina parameter editors';
		  initialExtent: 500 @ 220;
		  open
]

{ #category : 'initialization' }
LmParameterPresenter >> configureInput [
	"Adapt my input to the range or choices of my parameter; nothing by default."

	
]

{ #category : 'accessing' }
LmParameterPresenter >> currentValue [
	"Answer the current value of my parameter in the edited layout."

	^ parameter valueIn: editedLayout
]

{ #category : 'layout' }
LmParameterPresenter >> defaultLayout [

	^ SpBoxLayout newLeftToRight
		  spacing: 8;
		  add: label width: 130;
		  add: self input;
		  yourself
]

{ #category : 'api - editing' }
LmParameterPresenter >> enter: anObject [
	"Show anObject as if a user had entered it: the edited layout changes when my parameter accepts it."

	self showValue: anObject
]

{ #category : 'accessing' }
LmParameterPresenter >> helpText [

	^ parameter help
]

{ #category : 'initialization' }
LmParameterPresenter >> initialize [

	super initialize.
	changeAction := [ :value |  ]
]

{ #category : 'initialization' }
LmParameterPresenter >> initializeInput [
	"Create the presenter showing my value and connect its changes to valueChanged:."

	self subclassResponsibility
]

{ #category : 'initialization' }
LmParameterPresenter >> initializePresenters [

	label := self newLabel.
	self initializeInput
]

{ #category : 'accessing' }
LmParameterPresenter >> input [
	"Answer the presenter showing my value, put next to my label."

	^ input
]

{ #category : 'accessing' }
LmParameterPresenter >> labelText [
	"Answer the text naming me in a form: the label of my parameter."

	^ parameter label
]

{ #category : 'accessing' }
LmParameterPresenter >> nestedEditors [
	"Answer the editors of the parameters held by my value: none, unless my value is a layout."

	^ #(  )
]

{ #category : 'accessing' }
LmParameterPresenter >> parameter [

	^ parameter
]

{ #category : 'initialization' }
LmParameterPresenter >> setParameter: aParameter layout: aLayout [

	parameter := aParameter.
	editedLayout := aLayout.
	label
		label: aParameter label;
		help: aParameter help.
	self configureInput.
	self showValue: self currentValue
]

{ #category : 'updating' }
LmParameterPresenter >> showValue: anObject [
	"Show anObject in my input."

	self subclassResponsibility
]

{ #category : 'updating' }
LmParameterPresenter >> updateAfterValueChange [
	"My parameter just took a new value, before my watchers are told; nothing to do by default."

	
]

{ #category : 'private' }
LmParameterPresenter >> valueChanged: anObject [
	"My input shows anObject: set it in the edited layout when my parameter accepts it and it differs from the current value, then tell whoever watches me."

	(parameter accepts: anObject) ifFalse: [ ^ self ].
	anObject = self currentValue ifTrue: [ ^ self ].
	parameter value: anObject in: editedLayout.
	self updateAfterValueChange.
	changeAction value: anObject
]

{ #category : 'api - events' }
LmParameterPresenter >> whenValueChangedDo: aBlock [
	"Evaluate aBlock with the new value each time my parameter changes in the edited layout."

	changeAction := aBlock
]
