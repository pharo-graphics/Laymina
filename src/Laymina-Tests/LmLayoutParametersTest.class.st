"
I check the parameter descriptions of every layout a user can choose: accessors exist, defaults are accepted and applied, names are unique; and I check `LmParameter` itself.
"
Class {
	#name : 'LmLayoutParametersTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmLayoutParametersTest >> layoutClasses [
	"Answer the layouts a user can choose: those naming themselves."

	^ LmLayout namedLayoutClasses
]

{ #category : 'tests' }
LmLayoutParametersTest >> testChoiceParameterAcceptsOnlyItsChoices [

	| parameter |
	parameter := (LmParameter choice: #alignment)
		             choices: #( #start #end );
		             yourself.
	self assert: (parameter accepts: #end).
	self deny: (parameter accepts: #center)
]

{ #category : 'tests' }
LmLayoutParametersTest >> testEveryDefaultIsAccepted [

	self layoutClasses do: [ :layoutClass |
		layoutClass parameters do: [ :each |
			self assert: (each accepts: each default) description: layoutClass name , ' ' , each selector ] ]
]

{ #category : 'tests' }
LmLayoutParametersTest >> testEveryLayoutHasANameAndADescription [

	self layoutClasses do: [ :layoutClass |
		self assert: layoutClass layoutName isString.
		self assert: layoutClass description isString ]
]

{ #category : 'tests' }
LmLayoutParametersTest >> testEveryParameterHasAGetterAndASetter [

	self layoutClasses do: [ :layoutClass |
		layoutClass parameters do: [ :each |
			self assert: (layoutClass canUnderstand: each selector) description: layoutClass name , ' lacks ' , each selector.
			self
				assert: (layoutClass canUnderstand: each selector asMutator)
				description: layoutClass name , ' lacks ' , each selector asMutator ] ]
]

{ #category : 'tests' }
LmLayoutParametersTest >> testNewLayoutsStartWithTheDefaults [

	self layoutClasses do: [ :layoutClass |
		| layout |
		layout := layoutClass new.
		layoutClass parameters do: [ :each |
			each kind = #layout
				ifTrue: [ self assert: (each valueIn: layout) class equals: each default class ]
				ifFalse: [ self assert: (each valueIn: layout) equals: each default ] ] ]
]

{ #category : 'tests' }
LmLayoutParametersTest >> testNumberParameterRejectsValuesOutOfRange [

	| parameter |
	parameter := (LmParameter number: #gap)
		             minimum: 0;
		             maximum: 10;
		             yourself.
	self deny: (parameter accepts: -1).
	self deny: (parameter accepts: 11).
	self deny: (parameter accepts: #five).
	self assert: (parameter accepts: 10)
]

{ #category : 'tests' }
LmLayoutParametersTest >> testParameterSelectorsAreUnique [

	self layoutClasses do: [ :layoutClass |
		| selectors |
		selectors := layoutClass parameters collect: [ :each | each selector ].
		self assert: selectors asSet size equals: selectors size ]
]

{ #category : 'tests' }
LmLayoutParametersTest >> testValueInSetsTheLayout [

	| layout parameter |
	layout := LmFlowLayout new.
	parameter := LmFlowLayout parameters detect: [ :each | each selector = #horizontalGap ].
	parameter value: 42 in: layout.
	self assert: layout horizontalGap equals: 42
]
