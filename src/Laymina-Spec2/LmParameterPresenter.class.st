"
I edit one parameter of a layout, described by an `LmParameter`: a label with its help, next to an input that shows the current value and sets the new one in the layout. My subclasses each edit one kind of parameter (`kind`); `for:on:` picks the right one, so a tool builds a form for any layout from its class-side `parameters` without knowing them.

## Examples

```
LmParameterPresenter exampleAllKinds
```

## Design Rationale

- **The parameter does the work.** I read and write through `LmParameter>>valueIn:` and `value:in:`, so I edit any object with a getter and a setter of that name: a layout, but also the `extent` of an `LmNode` or the `layout` of an `LmGraph`.
- **Invalid values are ignored, not corrected.** A value the parameter does not accept (`LmParameter>>accepts:`, e.g. a number below its minimum) stays in my input but does not reach the layout.
- **One subclass per kind** keeps each input simple and lets a new kind come with its own editor; `classFor:` always searches from me, whichever editor class receives it.
- **No nil action.** Until a watcher is given with `whenValueChangedDo:`, my change action is a block doing nothing.

## Usage

Who creates editors and who uses them:

1. `LmLayoutStudioPresenter>>showEditors` creates one editor per parameter of the edited layout, through `classFor:` and `setParameter:layout:`, and watches it with `whenValueChangedDo:` to draw its preview again; `for:on:` does the same for standalone use.
2. A user changes the input; my subclass sends `valueChanged:`, which sets the value in the layout when the parameter accepts it and it differs from the current one, then evaluates the change action. `enter:` does the same from code.
3. An editor is bound to one parameter of one layout; the studio drops its editors when another layout is chosen.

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

{ #category : 'accessing' }
LmParameterPresenter class >> classFor: aParameter [
	"Answer the editor class of the kind of aParameter, whichever editor class I am."

	^ LmParameterPresenter allSubclasses detect: [ :each | each kind = aParameter kind ]
]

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

{ #category : 'instance creation' }
LmParameterPresenter class >> for: aParameter on: aLayout [
	"Answer an editor of aParameter in aLayout, showing its current value."

	^ (self classFor: aParameter) new
		  setParameter: aParameter layout: aLayout;
		  yourself
]

{ #category : 'accessing' }
LmParameterPresenter class >> kind [
	"Answer the kind of LmParameter I edit (see LmParameter class>>number:, boolean:, ...)."

	^ self subclassResponsibility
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

{ #category : 'private' }
LmParameterPresenter >> valueChanged: anObject [
	"My input shows anObject: set it in the edited layout when my parameter accepts it and it differs from the current value, then tell whoever watches me."

	(parameter accepts: anObject) ifFalse: [ ^ self ].
	anObject = self currentValue ifTrue: [ ^ self ].
	parameter value: anObject in: editedLayout.
	changeAction value: anObject
]

{ #category : 'api - events' }
LmParameterPresenter >> whenValueChangedDo: aBlock [
	"Evaluate aBlock with the new value each time my parameter changes in the edited layout."

	changeAction := aBlock
]
