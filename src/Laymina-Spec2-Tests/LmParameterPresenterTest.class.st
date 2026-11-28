"
I check that each message of `LmParameterFormBuilder` gives its parameter the editor of its kind, that an editor shows the current value, and that entering a value sets it in the edited object only when the parameter accepts it.
"
Class {
	#name : 'LmParameterPresenterTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Spec2-Tests',
	#package : 'Laymina-Spec2-Tests'
}

{ #category : 'helpers' }
LmParameterPresenterTest >> editorOf: aSelector in: aLayout [

	^ (LmParameterFormBuilder editorsOf: aLayout) detect: [ :each | each parameter selector = aSelector ]
]

{ #category : 'helpers' }
LmParameterPresenterTest >> editorOfOneParameter: aBlock on: anObject [
	"Answer the editor of the single parameter that aBlock describes to a form builder, editing anObject."

	| builder |
	builder := LmParameterFormBuilder new.
	aBlock value: builder.
	^ (builder editorsOn: anObject) first
]

{ #category : 'tests' }
LmParameterPresenterTest >> testALayoutGetsOneEditorPerParameter [

	self
		assert: ((LmParameterFormBuilder editorsOf: LmTreeLayout new) collect: [ :each | each parameter selector ] as: Array)
		equals: (LmTreeLayout parameters collect: [ :each | each selector ] as: Array)
]

{ #category : 'tests' }
LmParameterPresenterTest >> testChangeActionReceivesTheNewValue [

	| editor values |
	editor := self editorOf: #horizontalGap in: LmGridLayout new.
	values := OrderedCollection new.
	editor whenValueChangedDo: [ :each | values add: each ].
	editor enter: 25.
	editor enter: 25.
	self assert: values asArray equals: #( 25 )
]

{ #category : 'tests' }
LmParameterPresenterTest >> testChoosingALayoutClassSetsANewLayoutOfThatClass [

	| graph |
	graph := LmGraph new.
	(self editorOfOneParameter: [ :builder | builder layout: #layout ] on: graph) enter: LmTreeLayout new.
	self assert: graph layout class equals: LmTreeLayout
]

{ #category : 'tests' }
LmParameterPresenterTest >> testChoosingAnotherLayoutClassShowsItsParameters [

	| editor |
	editor := self editorOf: #componentLayout in: LmComponentsLayout new.
	editor enter: LmGridLayout new.
	self
		assert: (editor nestedEditors collect: [ :each | each parameter selector ] as: Array)
		equals: (LmGridLayout parameters collect: [ :each | each selector ] as: Array)
]

{ #category : 'tests' }
LmParameterPresenterTest >> testChoosingTheSameLayoutClassKeepsTheLayout [

	| graph layout |
	layout := LmTreeLayout new.
	graph := LmGraph new.
	graph layout: layout.
	(self editorOfOneParameter: [ :builder | builder layout: #layout ] on: graph) enter: LmTreeLayout new.
	self assert: graph layout identicalTo: layout
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEachBuilderMessageGivesItsEditor [

	| builder |
	builder := LmParameterFormBuilder new.
	builder
		number: #gap;
		boolean: #isSquare;
		point: #extent;
		choice: #orientation;
		layout: #layout.
	self assert: (builder parameters collect: [ :each | builder editorClassOf: each ] as: Array) equals: {
		LmNumberParameterPresenter.
		LmBooleanParameterPresenter.
		LmPointParameterPresenter.
		LmChoiceParameterPresenter.
		LmLayoutParameterPresenter }
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEditingANestedParameterSetsTheNestedLayout [

	| layout editor |
	layout := LmComponentsLayout new.
	editor := self editorOf: #componentLayout in: layout.
	(editor nestedEditors detect: [ :each | each parameter selector = #horizontalGap ]) enter: 33.
	self assert: layout componentLayout horizontalGap equals: 33
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEditingANestedParameterTellsTheLayoutEditorWatchers [

	| layout editor values |
	layout := LmComponentsLayout new.
	editor := self editorOf: #componentLayout in: layout.
	values := OrderedCollection new.
	editor whenValueChangedDo: [ :each | values add: each ].
	(editor nestedEditors detect: [ :each | each parameter selector = #verticalGap ]) enter: 44.
	self assert: values asArray equals: { layout componentLayout }
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEditorShowsTheCurrentValue [

	| layout |
	layout := LmGridLayout new
		          horizontalGap: 7;
		          yourself.
	self assert: (self editorOf: #horizontalGap in: layout) input number equals: 7
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEnteringABooleanSetsTheLayout [

	| layout |
	layout := LmGridLayout new.
	(self editorOf: #isSquare in: layout) enter: false.
	self deny: layout isSquare
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEnteringAChoiceSetsTheLayout [

	| layout |
	layout := LmTreeLayout new.
	(self editorOf: #orientation in: layout) enter: #leftRight.
	self assert: layout orientation equals: #leftRight
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEnteringANumberBelowTheMinimumKeepsTheLayout [

	| layout |
	layout := LmGridLayout new.
	(self editorOf: #horizontalGap in: layout) enter: -5.
	self assert: layout horizontalGap equals: 10
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEnteringANumberSetsTheLayout [

	| layout |
	layout := LmGridLayout new.
	(self editorOf: #horizontalGap in: layout) enter: 25.
	self assert: layout horizontalGap equals: 25
]

{ #category : 'tests' }
LmParameterPresenterTest >> testEnteringAPointSetsTheEditedObject [

	| node |
	node := LmGraph new addNode: #a extent: 40 @ 20.
	(self editorOfOneParameter: [ :builder | builder point: #extent ] on: node) enter: 60 @ 30.
	self assert: node extent equals: 60 @ 30
]

{ #category : 'tests' }
LmParameterPresenterTest >> testLayoutChoicesLeaveOutLayoutsThatSizeNodes [

	| editor |
	editor := self editorOf: #componentLayout in: LmComponentsLayout new.
	self deny: (editor input items includes: LmTreeMapLayout).
	self assert: (editor input items includes: LmRectanglePackLayout)
]

{ #category : 'tests' }
LmParameterPresenterTest >> testLayoutEditorShowsTheParametersOfItsLayout [

	| editor |
	editor := self editorOf: #componentLayout in: LmComponentsLayout new.
	self
		assert: (editor nestedEditors collect: [ :each | each parameter selector ] as: Array)
		equals: (LmTreeLayout parameters collect: [ :each | each selector ] as: Array)
]
